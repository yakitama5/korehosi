package com.yakuran.family_wish_list

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity: FlutterActivity() {
    private val incomingShares by lazy { IncomingShareStore(applicationContext) }
    private val incomingShareHandler by lazy {
        IncomingShareIntentHandler(applicationContext, incomingShares, copyExecutor)
    }
    private var incomingShareChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // 再生成で渡る Intent は処理済み。Flutter の起動より前に保留する。
        if (savedInstanceState == null) {
            incomingShareHandler.handle(intent, ::notifyIncomingShare)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        // Branch などの plugin の処理を残す
        super.onNewIntent(intent)
        incomingShareHandler.handle(intent, ::notifyIncomingShare)
    }

    private fun notifyIncomingShare() = runOnUiThread {
        incomingShareChannel?.invokeMethod("onIncomingShare", null)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        incomingShareChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "korehosi/incoming_share",
        ).apply { setMethodCallHandler(::onIncomingShareCall) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        incomingShareChannel?.setMethodCallHandler(null)
        incomingShareChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun onIncomingShareCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // コピー中の画像は含めず、登録後に合図で知らせる
            "getPending" -> onShareThread(result) {
                incomingShares.pending(System.currentTimeMillis()).map {
                    mapOf(
                        "v" to 1,
                        "kind" to if (it.isImage) "image" else "text",
                        "id" to it.id,
                        "receivedAt" to it.receivedAt,
                        "source" to "android_send",
                        "text" to it.text,
                        "imagePath" to it.imagePath,
                        "imageError" to it.imageError,
                    )
                }
            }
            "ack" -> onShareThread(result) {
                call.argument<String>("id")?.let(incomingShares::ack)
                null
            }
            "clear" -> onShareThread(result) {
                incomingShares.clear()
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun onShareThread(result: MethodChannel.Result, action: () -> Any?) {
        shareExecutor.execute {
            try {
                val value = action()
                runOnUiThread { result.success(value) }
            } catch (_: Exception) {
                // 例外の内容には共有の情報が含まれ得るため、渡さない
                runOnUiThread { result.error("incoming_share", null, null) }
            }
        }
    }

    companion object {
        private val shareExecutor = Executors.newSingleThreadExecutor()

        // 応答しない提供元があっても、他の操作とコピーを止めない
        private val copyExecutor = Executors.newCachedThreadPool()
    }
}
