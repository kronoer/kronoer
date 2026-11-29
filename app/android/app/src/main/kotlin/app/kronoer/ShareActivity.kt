package app.kronoer

import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID

/**
 * Text and photos shared from another app, saved as a new Entry. Runs `shareMain` in an engine of
 * its own, in the sharing app's task, with every channel [MainActivity] has, and finishes back to
 * that app. The core gives both engines the same store.
 */
class ShareActivity : MainActivity() {
    /** The copies handed to Dart, deleted when the share ends; Dart deletes those it prepares. */
    private val copies = mutableListOf<File>()

    override fun getDartEntrypointFunctionName() = "shareMain"

    override fun onDestroy() {
        // Leaving "Save to" leaves its copies unused. The editor closes only once its photos are
        // prepared, so none is still being read.
        if (isFinishing) synchronized(copies) { copies.forEach { it.delete() } }
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.kronoer/share")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> read(result)
                    "finish" -> {
                        finish()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Answers with what was shared: `subject` and `text` (either may be null), `images` (the
     * paths of copies in the cache, at most [MAX_IMAGES]), `unreadable` (how many of those could
     * not be copied), and `more` (whether more images were shared than [MAX_IMAGES]).
     *
     * The images are copied now, while the grant to read them lasts; Dart deletes each copy once
     * it is prepared.
     */
    private fun read(result: MethodChannel.Result) {
        val subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        val streams = if (intent.type?.startsWith("image/") == true) streams(intent) else emptyList()
        Thread {
            val dir = File(cacheDir, SHARED_DIR).apply { mkdirs() }
            deleteOld(dir)
            val images = mutableListOf<String>()
            var unreadable = 0
            for (uri in streams.take(MAX_IMAGES)) {
                val copy = copy(uri, dir)
                if (copy == null) {
                    unreadable++
                } else {
                    synchronized(copies) { copies += copy }
                    images += copy.absolutePath
                }
            }
            runOnUiThread {
                result.success(
                    mapOf(
                        "subject" to subject,
                        "text" to text,
                        "images" to images,
                        "unreadable" to unreadable,
                        "more" to (streams.size > MAX_IMAGES),
                    ),
                )
            }
        }.start()
    }

    /** The images an intent carries: in `EXTRA_STREAM`, or else in its clip. */
    @Suppress("DEPRECATION")
    private fun streams(intent: Intent): List<Uri> {
        val extra: List<Uri> = when (intent.action) {
            Intent.ACTION_SEND -> listOfNotNull(
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                },
            )
            Intent.ACTION_SEND_MULTIPLE ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
                }.orEmpty()
            else -> emptyList()
        }
        if (extra.isNotEmpty()) return extra
        val clip = intent.clipData ?: return emptyList()
        return (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
    }

    /**
     * Copies the image at [uri] into a new file in [dir] named by Kronoer, never by the sender, so
     * a crafted name cannot reach another folder. Only `content:` URIs from other apps: a `file:`
     * URI or one of Kronoer's own providers could point at Kronoer's private files. Null when it
     * cannot be read or is larger than [MAX_BYTES].
     */
    private fun copy(uri: Uri, dir: File): File? {
        if (uri.scheme != "content" || uri.authority?.startsWith(packageName) != false) return null
        val file = File(dir, UUID.randomUUID().toString())
        return try {
            val input = contentResolver.openInputStream(uri) ?: return null
            input.use {
                file.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        total += read
                        if (total > MAX_BYTES) throw IOException("larger than $MAX_BYTES bytes")
                        output.write(buffer, 0, read)
                    }
                }
            }
            file
        } catch (e: Exception) {
            // A provider may throw anything: SecurityException, IOException, and more.
            file.delete()
            null
        }
    }

    /** Deletes copies a share that ended early (the process was killed) left behind. */
    private fun deleteOld(dir: File) {
        val before = System.currentTimeMillis() - OLD_AFTER_MS
        dir.listFiles()?.filter { it.lastModified() < before }?.forEach { it.delete() }
    }

    private companion object {
        const val SHARED_DIR = "shared"

        /** As many as an Entry holds. */
        const val MAX_IMAGES = 20

        /** Far above any photo, so a huge file cannot fill the cache. */
        const val MAX_BYTES = 64L * 1024 * 1024

        const val OLD_AFTER_MS = 24L * 60 * 60 * 1000
    }
}
