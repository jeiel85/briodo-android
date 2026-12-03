package app.briodo

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.google.ai.edge.litertlm.Backend
import com.google.ai.edge.litertlm.Contents
import com.google.ai.edge.litertlm.Conversation
import com.google.ai.edge.litertlm.ConversationConfig
import com.google.ai.edge.litertlm.Engine
import com.google.ai.edge.litertlm.EngineConfig
import com.google.ai.edge.litertlm.SamplerConfig
import com.google.ai.edge.litertlm.ThinkingConfig
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * 기기 안에서 도는 언어 모델(LiteRT-LM, .litertlm 파일)을 Flutter 쪽에 내주는 채널.
 *
 * 모델을 올리는 데 몇 초, 답을 만드는 데도 몇 초가 걸리므로 모든 작업은 전용 스레드 하나에서 차례로 돌리고
 * 결과만 메인 스레드로 돌려준다. 요청마다 대화를 새로 만들어 앞선 입력이 다음 해석에 섞이지 않게 한다.
 */
class OnDeviceLlm(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, CHANNEL)
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    // worker 스레드에서만 바꾼다.
    private var engine: Engine? = null
    private var loadedPath: String? = null

    @Volatile
    private var running: Conversation? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "load" -> {
                val path = call.argument<String>("modelPath")
                if (path.isNullOrEmpty()) {
                    result.error("INVALID_ARGUMENT", "modelPath is empty", null)
                    return
                }
                runOnWorker(result, "LOAD_FAILED") {
                    load(path)
                    true
                }
            }
            "generate" -> {
                val path = call.argument<String>("modelPath")
                val system = call.argument<String>("system") ?: ""
                val prompt = call.argument<String>("prompt")
                val maxOutputTokens = call.argument<Int>("maxOutputTokens") ?: 192
                if (path.isNullOrEmpty() || prompt.isNullOrEmpty()) {
                    result.error("INVALID_ARGUMENT", "modelPath or prompt is empty", null)
                    return
                }
                runOnWorker(result, "GENERATE_FAILED") {
                    load(path)
                    generate(system, prompt, maxOutputTokens)
                }
            }
            "cancel" -> {
                // 돌고 있는 생성을 멈춘다. 멈춘 요청은 오류로 끝나고, Dart 쪽은 그 결과를 버린다.
                try {
                    running?.cancelProcess()
                } catch (_: Throwable) {
                }
                result.success(true)
            }
            "unload" -> runOnWorker(result, "UNLOAD_FAILED") {
                unload()
                true
            }
            else -> result.notImplemented()
        }
    }

    private fun load(path: String) {
        if (engine != null && loadedPath == path) return
        unload()
        if (!File(path).exists()) {
            throw IllegalStateException("Model file not found: $path")
        }
        val created = Engine(
            EngineConfig(
                modelPath = path,
                backend = Backend.CPU(),
                // 두 번째 로딩부터 빨라지도록 엔진 캐시를 앱 캐시 폴더에 둔다.
                cacheDir = context.cacheDir.path,
            )
        )
        try {
            created.initialize()
        } catch (t: Throwable) {
            try {
                created.close()
            } catch (_: Throwable) {
            }
            throw t
        }
        engine = created
        loadedPath = path
    }

    private fun generate(system: String, prompt: String, maxOutputTokens: Int): String {
        val current = engine ?: throw IllegalStateException("Model is not loaded")
        val config = ConversationConfig(
            // 시스템 메시지가 비어 있으면 일부 모델의 채팅 템플릿이 실패하므로 항상 넣는다.
            systemInstruction = Contents.of(system.ifEmpty { "You are a helpful assistant." }),
            // 구조화된 답을 받는 용도라 가장 확률 높은 토큰만 고른다(매번 같은 결과).
            samplerConfig = SamplerConfig(topK = 1, topP = 1.0, temperature = 0.0),
            maxOutputToken = maxOutputTokens,
            // 생각 과정을 켜 두면 짧은 입력에서 답 없이 토큰만 쓰는 모델이 있다.
            thinkingConfig = ThinkingConfig(enableThinking = false),
        )
        current.createConversation(config).use { conversation ->
            running = conversation
            try {
                return conversation.sendMessage(prompt).toString()
            } finally {
                running = null
            }
        }
    }

    private fun unload() {
        try {
            engine?.close()
        } catch (_: Throwable) {
        }
        engine = null
        loadedPath = null
    }

    private fun <T> runOnWorker(result: MethodChannel.Result, errorCode: String, block: () -> T) {
        worker.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (t: Throwable) {
                // 네이티브 라이브러리가 없는 기기(32비트 등)의 UnsatisfiedLinkError도 여기로 온다.
                val code = if (t is UnsatisfiedLinkError) "UNSUPPORTED_DEVICE" else errorCode
                main.post { result.error(code, t.message ?: t.javaClass.simpleName, null) }
            }
        }
    }

    /** 액티비티가 끝날 때 모델 메모리를 돌려준다. */
    fun dispose() {
        channel.setMethodCallHandler(null)
        try {
            running?.cancelProcess()
        } catch (_: Throwable) {
        }
        worker.execute { unload() }
        worker.shutdown()
    }

    companion object {
        const val CHANNEL = "app.briodo/ondevice_llm"
    }
}
