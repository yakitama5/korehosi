package com.yakuran.family_wish_list

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val incomingShares by lazy { IncomingShareStore(applicationContext) }
    private val incomingShareHandler by lazy { IncomingShareIntentHandler(incomingShares) }
    private var incomingShareChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // 再生成で渡る Intent は処理済み。Flutter の起動より前に保留する。
        if (savedInstanceState == null) {
            incomingShareHandler.handle(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        // Branch などの plugin の処理を残す
        super.onNewIntent(intent)
        if (incomingShareHandler.handle(intent)) {
            incomingShareChannel?.invokeMethod("onIncomingShare", null)
        }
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
            "getPending" -> result.success(
                incomingShares.pending(System.currentTimeMillis()).map {
                    mapOf(
                        "v" to 1,
                        "kind" to "text",
                        "id" to it.id,
                        "receivedAt" to it.receivedAt,
                        "source" to "android_send",
                        "text" to it.text,
                    )
                },
            )
            "ack" -> {
                call.argument<String>("id")?.let(incomingShares::ack)
                result.success(null)
            }
            "clear" -> {
                incomingShares.clear()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
