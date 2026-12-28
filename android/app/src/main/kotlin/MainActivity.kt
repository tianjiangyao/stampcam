package com.stampcam.app

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val galleryChannel = "com.stampcam.app/gallery"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 原生保存图片到相册，避免 gal / image_gallery_saver 等第三方插件的 Gradle 兼容问题
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, galleryChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveImage" && call.arguments is ByteArray) {
                    val bytes = call.arguments as ByteArray
                    val name = "stampcam_${System.currentTimeMillis()}.jpg"
                    try {
                        val saved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val values = ContentValues().apply {
                                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                                put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/StampCam")
                                put(MediaStore.Images.Media.IS_PENDING, 1)
                            }
                            val resolver = contentResolver
                            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                                ?: throw IllegalStateException("MediaStore insert failed")
                            resolver.openOutputStream(uri).use { out ->
                                out?.write(bytes)
                            }
                            values.clear()
                            values.put(MediaStore.Images.Media.IS_PENDING, 0)
                            resolver.update(uri, values, null, null)
                            uri.toString()
                        } else {
                            val dir = File(
                                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
                                "StampCam"
                            )
                            if (!dir.exists()) dir.mkdirs()
                            val file = File(dir, name)
                            FileOutputStream(file).use { it.write(bytes) }
                            file.absolutePath
                        }
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error("SAVE_FAILED", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
