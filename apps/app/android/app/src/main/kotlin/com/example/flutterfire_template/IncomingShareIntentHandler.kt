package com.yakuran.family_wish_list

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import java.util.UUID
import java.util.concurrent.Executor
import java.util.concurrent.atomic.AtomicBoolean

/** 共有の Intent を保留へ書き込む。内容はログに出さない。 */
class IncomingShareIntentHandler(
    private val context: Context,
    private val store: IncomingShareStore,
    private val executor: Executor,
    private val schedule: (Long, Runnable) -> Unit = { delay, task ->
        Handler(Looper.getMainLooper()).postDelayed(task, delay)
    },
    private val now: () -> Long = System::currentTimeMillis,
) {
    /**
     * 受け付けた場合は true。[onStored] は保留に登録した後に呼ぶ。
     * 画像はコピーを終えてから登録する。
     */
    fun handle(intent: Intent?, onStored: () -> Unit = {}): Boolean {
        if (intent == null ||
            intent.action != Intent.ACTION_SEND ||
            // 最近使ったアプリからの再起動は、処理済みの共有
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        ) {
            return false
        }
        return try {
            when {
                intent.getBooleanExtra(EXTRA_HANDLED, false) -> false
                intent.type == MIME_TYPE -> handleText(intent, onStored)
                intent.type?.startsWith(IMAGE_TYPE_PREFIX) == true ->
                    handleImage(intent, onStored)
                else -> false
            }
        } catch (_: Exception) {
            // 他アプリが渡す値で起動を失敗させない
            false
        }
    }

    private fun handleText(intent: Intent, onStored: () -> Unit): Boolean {
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT) ?: return false
        store.add(text.toString(), now())
        intent.putExtra(EXTRA_HANDLED, true)
        onStored()
        return true
    }

    private fun handleImage(intent: Intent, onStored: () -> Unit): Boolean {
        val uri = intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        if (uri == null || !isExternalContent(uri)) {
            return false
        }
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString().orEmpty()
        val receivedAt = now()
        intent.putExtra(EXTRA_HANDLED, true)
        val id = UUID.randomUUID().toString()
        val generation = store.beginCopy(id)
        val settled = AtomicBoolean()
        fun register(error: String?) {
            try {
                if (store.finishCopy(id, generation, text, receivedAt, error)) {
                    onStored()
                }
            } catch (_: Exception) {
                // 保留に登録できない場合は何も残さない
            }
        }
        // 提供元が応答しないコピーは待ち続けず、読めなかった扱いにする
        schedule(COPY_TIMEOUT_MILLIS, Runnable {
            if (settled.compareAndSet(false, true)) {
                register(ERROR_UNREADABLE)
            }
        })
        // URI の権限があるうちに、別スレッドでコピーする
        executor.execute {
            val error = try {
                copy(uri, id)
            } catch (_: Exception) {
                ERROR_UNREADABLE
            }
            if (settled.compareAndSet(false, true)) {
                register(error)
            } else {
                store.discardImage(id)
            }
        }
        return true
    }

    /**
     * 他のアプリが提供する content URI だけを受け付ける。
     * アプリ内部のファイルを読まされないようにする。
     */
    private fun isExternalContent(uri: Uri): Boolean {
        if (uri.scheme != "content") {
            return false
        }
        val authority = uri.authority?.substringAfterLast('@') ?: return false
        val packageName = context.packageName
        return authority != packageName &&
            !authority.startsWith("$packageName.") &&
            context.packageManager.resolveContentProvider(authority, 0)
                ?.packageName != packageName
    }

    /** 失敗した場合は理由を返し、ファイルを残さない */
    private fun copy(uri: Uri, id: String): String? {
        val file = store.imageFile(id)
        val error = try {
            context.contentResolver.openInputStream(uri)!!.use { input ->
                file.outputStream().use { output ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    var result: String? = null
                    while (result == null) {
                        val length = input.read(buffer)
                        if (length < 0) {
                            break
                        }
                        total += length
                        if (total >= MAX_IMAGE_BYTES) {
                            result = ERROR_TOO_LARGE
                        } else {
                            output.write(buffer, 0, length)
                        }
                    }
                    result
                }
            }
        } catch (_: Exception) {
            ERROR_UNREADABLE
        }
        if (error != null) {
            file.delete()
        }
        return error
    }

    companion object {
        const val MIME_TYPE = "text/plain"
        const val IMAGE_TYPE_PREFIX = "image/"
        const val MAX_IMAGE_BYTES = 10 * 1024 * 1024L
        const val COPY_TIMEOUT_MILLIS = 30_000L
        const val ERROR_TOO_LARGE = "too_large"
        const val ERROR_UNREADABLE = "unreadable"
        const val EXTRA_HANDLED = "com.yakuran.family_wish_list.INCOMING_SHARE_HANDLED"
    }
}
