package app.briodo

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var onDeviceLlm: OnDeviceLlm? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        onDeviceLlm = OnDeviceLlm(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        // 웹 주소를 기기의 브라우저로 연다. 열 앱이 없으면 false.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.briodo/links")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") return@setMethodCallHandler result.notImplemented()
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        onDeviceLlm?.dispose()
        onDeviceLlm = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
