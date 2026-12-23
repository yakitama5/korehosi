package com.yakuran.family_wish_list

import android.content.Intent

/** 共有の Intent を保留へ書き込む。内容はログに出さない。 */
class IncomingShareIntentHandler(
    private val store: IncomingShareStore,
    private val now: () -> Long = System::currentTimeMillis,
) {
    /** 保留に追加した場合は true */
    fun handle(intent: Intent?): Boolean {
        if (intent == null ||
            intent.action != Intent.ACTION_SEND ||
            intent.type != MIME_TYPE ||
            // 最近使ったアプリからの再起動は、処理済みの共有
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        ) {
            return false
        }
        return try {
            val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)
            if (text == null || intent.getBooleanExtra(EXTRA_HANDLED, false)) {
                false
            } else {
                store.add(text.toString(), now())
                intent.putExtra(EXTRA_HANDLED, true)
                true
            }
        } catch (_: Exception) {
            // 他アプリが渡す値で起動を失敗させない
            false
        }
    }

    companion object {
        const val MIME_TYPE = "text/plain"
        const val EXTRA_HANDLED = "com.yakuran.family_wish_list.INCOMING_SHARE_HANDLED"
    }
}
