package app.kronoer

import android.content.Context
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.provider.Settings

/**
 * The device's notification sounds, for the Sound picker: listed and played with
 * [RingtoneManager], which needs no permission. Sounds from the user's own files are not offered.
 */
object NotificationSounds {
    /** The sound playing now, stopped when another is picked or the picker closes. */
    private var playing: Ringtone? = null

    /** The device default's name, and every notification sound under the name Android gives it. */
    fun list(context: Context): Map<String, Any?> {
        val manager = RingtoneManager(context).apply { setType(RingtoneManager.TYPE_NOTIFICATION) }
        val tones = mutableListOf<Map<String, String>>()
        manager.cursor.use { cursor ->
            while (cursor.moveToNext()) {
                tones += mapOf(
                    "title" to cursor.getString(RingtoneManager.TITLE_COLUMN_INDEX),
                    "uri" to manager.getRingtoneUri(cursor.position).toString(),
                )
            }
        }
        val default = RingtoneManager.getActualDefaultRingtoneUri(
            context,
            RingtoneManager.TYPE_NOTIFICATION,
        )
        return mapOf(
            "defaultTitle" to default?.let { title(context, it) },
            "tones" to tones,
        )
    }

    /** The name Android gives the sound at [uri]. */
    fun title(context: Context, uri: Uri): String? =
        RingtoneManager.getRingtone(context, uri)?.getTitle(context)

    /** Plays [sound] ("default", "silent", or a URI) once, as a notification would. */
    fun play(context: Context, sound: String) {
        stop()
        val uri = when (sound) {
            "silent" -> return
            "default" -> Settings.System.DEFAULT_NOTIFICATION_URI
            else -> Uri.parse(sound)
        }
        playing = RingtoneManager.getRingtone(context, uri)?.apply {
            audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            play()
        }
    }

    fun stop() {
        playing?.stop()
        playing = null
    }
}
