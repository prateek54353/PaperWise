package org.paperwise.app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.multipdf.PDFMergerUtility
import com.tom_roush.pdfbox.pdmodel.PDDocument
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pending: Intent? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) pending = intent
        super.onCreate(savedInstanceState)
        PDFBoxResourceLoader.init(applicationContext)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        pending = intent
        channel?.invokeMethod("shared", null)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "paperwise/native")
        channel!!.setMethodCallHandler { call, result ->
            thread {
                try {
                    val value: Any? = when (call.method) {
                        "takeShared" -> takeShared()
                        "merge" -> {
                            val merger = PDFMergerUtility()
                            call.argument<List<String>>("inputs")!!.forEach { merger.addSource(File(it)) }
                            merger.destinationFileName = call.argument<String>("output")!!
                            merger.mergeDocuments(MemoryUsageSetting.setupTempFileOnly())
                            null
                        }
                        "extract" -> {
                            PDDocument.load(File(call.argument<String>("input")!!)).use { source ->
                                PDDocument().use { out ->
                                    call.argument<List<Int>>("pages")!!.forEach { out.importPage(source.getPage(it - 1)) }
                                    out.save(call.argument<String>("output")!!)
                                }
                            }
                            null
                        }
                        else -> throw IllegalArgumentException("Unknown method " + call.method)
                    }
                    runOnUiThread { result.success(value) }
                } catch (e: Exception) {
                    runOnUiThread { result.error("native", e.message, null) }
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun takeShared(): List<Map<String, String>> {
        val source = pending ?: return emptyList()
        pending = null
        val uris: List<Uri> = when (source.action) {
            Intent.ACTION_VIEW -> listOfNotNull(source.data)
            Intent.ACTION_SEND -> listOfNotNull(source.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))
            Intent.ACTION_SEND_MULTIPLE -> source.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: emptyList()
            else -> emptyList()
        }
        return uris.filter { it.scheme == "content" }.mapIndexedNotNull { index, uri ->
            val type = contentResolver.getType(uri) ?: source.type ?: ""
            var name = "shared"
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) name = it.getString(0) ?: name
            }
            name = File(name).name
            val dir = File(cacheDir, "incoming/${System.nanoTime()}_$index").apply { mkdirs() }
            val target = File(dir, name)
            contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { input.copyTo(it) }
                mapOf("path" to target.path, "name" to name, "type" to type)
            }
        }
    }
}
