package app.briodo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var onDeviceLlm: OnDeviceLlm? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        onDeviceLlm = OnDeviceLlm(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        onDeviceLlm?.dispose()
        onDeviceLlm = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
