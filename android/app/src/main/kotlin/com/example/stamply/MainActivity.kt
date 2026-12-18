package com.example.stamply

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// 헬스 커넥트 권한 요청(registerForActivityResult)에 FragmentActivity가 필요하다
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 여권 내보내기: PNG를 갤러리(사진/Stamply)에 저장
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "stamply/gallery").setMethodCallHandler { call, result ->
            if (call.method != "saveImage") return@setMethodCallHandler result.notImplemented()
            val bytes = call.argument<ByteArray>("bytes")
            val name = call.argument<String>("name") ?: "stamply.png"
            if (bytes == null) return@setMethodCallHandler result.error("bad_args", "bytes 없음", null)
            if (Build.VERSION.SDK_INT < 29 &&
                checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 41)
                return@setMethodCallHandler result.error("permission", "저장 권한이 필요해요", null)
            }
            try {
                result.success(save(bytes, name))
            } catch (e: Exception) {
                result.error("save_failed", e.message, null)
            }
        }
    }

    private fun save(bytes: ByteArray, name: String): Boolean {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            if (Build.VERSION.SDK_INT >= 29) {
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Stamply")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }
        val resolver = contentResolver
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return false
        resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: return false
        if (Build.VERSION.SDK_INT >= 29) {
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        }
        return true
    }
}
