package app.kronoer

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.media.AudioAttributes
import android.net.Uri
import android.provider.Settings
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime

/**
 * The daily Writing reminder: one inexact alarm, which posts the notification and sets the next.
 *
 * Dart schedules it whenever the app opens or its settings change; this keeps what it needs to
 * schedule it again by itself after a restart, a time zone change, or a reminder. It never reads
 * the store: the notification's text is fixed, and the day to skip comes from Dart.
 */
object WritingReminder {
    const val EXTRA_OPENED = "app.kronoer.extra.REMINDER_OPENED"
    const val ACTION_REMIND = "app.kronoer.action.REMIND"

    /** The first channel's ID; Dart names the ones that replace it. */
    private const val FIRST_CHANNEL_ID = "writing_reminder"

    /** In English whatever the app language, as the device settings list it. */
    private const val CHANNEL_NAME = "Writing reminder"
    private const val NOTIFICATION_ID = 1

    private const val KEY_ON = "on"
    private const val KEY_HOUR = "hour"
    private const val KEY_MINUTE = "minute"
    private const val KEY_TEXT = "text"
    private const val KEY_SKIPPED = "skipped"
    private const val KEY_REMINDED = "reminded"
    private const val KEY_CHANNEL = "channel"
    private const val KEY_SOUND = "sound"
    private const val KEY_VIBRATION = "vibration"
    private const val KEY_HIGH_PRIORITY = "high_priority"

    /** Getar's Pendek and Panjang. */
    private val SHORT = longArrayOf(0, 200)
    private val LONG = longArrayOf(0, 500, 200, 500)

    /**
     * A channel's sound ("default", "silent", or a URI), vibration ("deviceDefault", "short",
     * "long", "off", or "custom"), and whether it shows at the top of the screen.
     */
    data class ChannelChoices(val sound: String, val vibration: String, val highPriority: Boolean)

    /**
     * Schedules the reminder at [first], then daily at [hour]:[minute] local time, except on
     * [skipped] (yyyy-MM-dd). Replaces any reminder scheduled before.
     */
    fun schedule(
        context: Context,
        first: Long,
        hour: Int,
        minute: Int,
        skipped: String?,
        text: String,
        channel: String,
        choices: ChannelChoices,
    ) {
        prefs(context).edit()
            .putBoolean(KEY_ON, true)
            .putInt(KEY_HOUR, hour)
            .putInt(KEY_MINUTE, minute)
            .putString(KEY_SKIPPED, skipped)
            .putString(KEY_TEXT, text)
            .putChoices(channel, choices)
            .apply()
        createChannel(context)
        val zone = ZoneId.systemDefault()
        val firstDay = Instant.ofEpochMilli(first).atZone(zone).toLocalDate()
        // Once a day: a day already reminded waits for the next.
        if (firstDay == reminded(context)) reschedule(context) else setAlarm(context, first)
    }

    fun cancel(context: Context) {
        prefs(context).edit().putBoolean(KEY_ON, false).apply()
        alarmManager(context).cancel(alarm(context))
    }

    /** Sets the next alarm from what was scheduled last, as after a restart. */
    fun reschedule(context: Context) {
        val prefs = prefs(context)
        if (!prefs.getBoolean(KEY_ON, false)) return
        val next = next(
            now = ZonedDateTime.now(),
            hour = prefs.getInt(KEY_HOUR, 20),
            minute = prefs.getInt(KEY_MINUTE, 0),
            skipped = prefs.getString(KEY_SKIPPED, null)?.let(LocalDate::parse),
            reminded = reminded(context),
        )
        setAlarm(context, next.toInstant().toEpochMilli())
    }

    /** Posts the notification and sets tomorrow's. */
    fun remind(context: Context) {
        val prefs = prefs(context)
        if (!prefs.getBoolean(KEY_ON, false)) return
        prefs.edit().putString(KEY_REMINDED, LocalDate.now().toString()).apply()
        val text = prefs.getString(KEY_TEXT, null)
        if (text != null) post(context, text)
        reschedule(context)
    }

    /**
     * The first [hour]:[minute] after [now] in [now]'s zone, on a day that is neither [skipped] nor
     * [reminded].
     */
    fun next(
        now: ZonedDateTime,
        hour: Int,
        minute: Int,
        skipped: LocalDate?,
        reminded: LocalDate?,
    ): ZonedDateTime {
        var day = now.toLocalDate()
        while (true) {
            // A time that a daylight saving change skips moves past the gap.
            val at = day.atTime(hour, minute).atZone(now.zone)
            if (at.isAfter(now) && day != skipped && day != reminded) return at
            day = day.plusDays(1)
        }
    }

    /** Whether Kronoer may notify, its Writing reminder channel included. */
    fun notificationsAllowed(context: Context): Boolean {
        val manager = notificationManager(context)
        if (!manager.areNotificationsEnabled()) return false
        val channel = manager.getNotificationChannel(channelId(context)) ?: return true
        return channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    /**
     * The channel [id]'s sound, vibration, and priority, as the device has them now, with the
     * sound's name; null when it does not exist.
     */
    fun readChannel(context: Context, id: String): Map<String, Any?>? {
        val channel = notificationManager(context).getNotificationChannel(id) ?: return null
        val sound = channel.sound
        val pattern = channel.vibrationPattern
        return mapOf(
            "sound" to when (sound) {
                null -> "silent"
                Settings.System.DEFAULT_NOTIFICATION_URI -> "default"
                else -> sound.toString()
            },
            "soundTitle" to sound
                ?.takeIf { it != Settings.System.DEFAULT_NOTIFICATION_URI }
                ?.let { NotificationSounds.title(context, it) },
            "vibration" to when {
                !channel.shouldVibrate() -> "off"
                pattern == null -> "deviceDefault"
                pattern.contentEquals(SHORT) -> "short"
                pattern.contentEquals(LONG) -> "long"
                else -> "custom"
            },
            "highPriority" to (channel.importance >= NotificationManager.IMPORTANCE_HIGH),
        )
    }

    /**
     * Makes the channel [to] with [choices] and everything else of the channel [from], then
     * deletes [from]: Android lets no app change a channel's sound, vibration, or importance once
     * it exists. The importance is copied unless the priority changed, so a reminder turned off
     * in Android stays off. A Do Not Disturb exception is lost.
     */
    fun replaceChannel(context: Context, from: String, to: String, choices: ChannelChoices) {
        val manager = notificationManager(context)
        val old = manager.getNotificationChannel(from)
        manager.createNotificationChannel(channel(to, choices, old))
        if (old != null) manager.deleteNotificationChannel(from)
        prefs(context).edit().putChoices(to, choices).apply()
    }

    private fun post(context: Context, text: String) {
        createChannel(context)
        // Opens the app as a tap on its icon does; MainActivity then shows the Book tab.
        val open = Intent(context, MainActivity::class.java)
            .putExtra(EXTRA_OPENED, true)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val notification = Notification.Builder(context, channelId(context))
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(context.getColor(R.color.ic_launcher_background))
            .setContentTitle("Kronoer")
            .setContentText(text)
            .setCategory(Notification.CATEGORY_REMINDER)
            // Nothing from any Entry or Book: safe in full on the lock screen.
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(
                    context,
                    0,
                    open,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
            .build()
        notificationManager(context).notify(NOTIFICATION_ID, notification)
    }

    /** Makes the reminder's channel with the choices kept for it, unless it exists. */
    private fun createChannel(context: Context) {
        val manager = notificationManager(context)
        val id = channelId(context)
        if (manager.getNotificationChannel(id) != null) return
        val prefs = prefs(context)
        val choices = ChannelChoices(
            sound = prefs.getString(KEY_SOUND, null) ?: "default",
            vibration = prefs.getString(KEY_VIBRATION, null) ?: "deviceDefault",
            highPriority = prefs.getBoolean(KEY_HIGH_PRIORITY, false),
        )
        manager.createNotificationChannel(channel(id, choices, null))
    }

    /** A channel [id] with [choices], and the rest from [old] when there is one. */
    private fun channel(id: String, choices: ChannelChoices, old: NotificationChannel?) =
        NotificationChannel(
            id,
            CHANNEL_NAME,
            when {
                old != null &&
                    (old.importance >= NotificationManager.IMPORTANCE_HIGH) == choices.highPriority
                -> old.importance
                choices.highPriority -> NotificationManager.IMPORTANCE_HIGH
                else -> NotificationManager.IMPORTANCE_DEFAULT
            },
        ).apply {
            setShowBadge(old?.canShowBadge() ?: false)
            if (old != null) {
                description = old.description
                group = old.group
                lockscreenVisibility = old.lockscreenVisibility
                enableLights(old.shouldShowLights())
                lightColor = old.lightColor
            }
            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            when (choices.sound) {
                "silent" -> setSound(null, null)
                "default" -> setSound(Settings.System.DEFAULT_NOTIFICATION_URI, attributes)
                else -> setSound(Uri.parse(choices.sound), attributes)
            }
            when (choices.vibration) {
                "off" -> enableVibration(false)
                "short" -> vibrationPattern = SHORT
                "long" -> vibrationPattern = LONG
                // Kept as it was, from Android's settings.
                "custom" -> {
                    enableVibration(old?.shouldVibrate() ?: true)
                    vibrationPattern = old?.vibrationPattern
                }
                // With no pattern, Android's own.
                else -> enableVibration(true)
            }
        }

    private fun SharedPreferences.Editor.putChoices(channel: String, choices: ChannelChoices) =
        putString(KEY_CHANNEL, channel)
            .putString(KEY_SOUND, choices.sound)
            .putString(KEY_VIBRATION, choices.vibration)
            .putBoolean(KEY_HIGH_PRIORITY, choices.highPriority)

    private fun channelId(context: Context): String =
        prefs(context).getString(KEY_CHANNEL, null) ?: FIRST_CHANNEL_ID

    private fun notificationManager(context: Context) =
        context.getSystemService(NotificationManager::class.java)

    /** Inexact: no exact alarm permission, so it may come a few minutes late, more so in Doze. */
    private fun setAlarm(context: Context, at: Long) {
        alarmManager(context).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(context))
    }

    private fun alarm(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, WritingReminderReceiver::class.java).setAction(ACTION_REMIND),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun reminded(context: Context): LocalDate? =
        prefs(context).getString(KEY_REMINDED, null)?.let(LocalDate::parse)

    private fun alarmManager(context: Context) =
        context.getSystemService(AlarmManager::class.java)

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences("writing_reminder", Context.MODE_PRIVATE)
}

/** The reminder's alarm, and the device events that clear or move alarms. */
class WritingReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            WritingReminder.ACTION_REMIND -> WritingReminder.remind(context)
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            -> WritingReminder.reschedule(context)
        }
    }
}
