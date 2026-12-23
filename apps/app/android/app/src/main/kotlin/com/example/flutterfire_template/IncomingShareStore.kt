package com.yakuran.family_wish_list

import android.content.Context
import android.content.SharedPreferences
import java.util.UUID
import org.json.JSONObject

/** 保留している受信 */
data class PendingShare(val id: String, val receivedAt: Long, val text: String)

/**
 * 共有された内容を Flutter が受け取るまで保持する。
 *
 * 契約は documents/adr/0001-external-share-receiving.md を参照。
 */
class IncomingShareStore(context: Context) {
    private val preferences: SharedPreferences =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun add(text: String, now: Long) {
        val editor = preferences.edit()
        val entries = prune(editor, now)
        // 追加する1件を含めて上限に収める
        entries.take((entries.size - MAX_ENTRIES + 1).coerceAtLeast(0))
            .forEach { editor.remove(it.id) }
        val value = JSONObject()
            .put(KEY_RECEIVED_AT, now)
            .put(KEY_TEXT, truncate(text))
        editor.putString(UUID.randomUUID().toString(), value.toString()).commit()
    }

    /** 受信時刻の昇順 */
    fun pending(now: Long): List<PendingShare> {
        val editor = preferences.edit()
        val entries = prune(editor, now)
        editor.commit()
        return entries
    }

    fun ack(id: String) {
        preferences.edit().remove(id).commit()
    }

    fun clear() {
        preferences.edit().clear().commit()
    }

    /** 期限切れと読めない内容を削除して、残りを受信時刻の昇順で返す */
    private fun prune(
        editor: SharedPreferences.Editor,
        now: Long,
    ): List<PendingShare> {
        val entries = mutableListOf<PendingShare>()
        for ((id, value) in preferences.all) {
            val entry = parse(id, value)
            if (entry == null || now - entry.receivedAt > LIFETIME_MILLIS) {
                editor.remove(id)
            } else {
                entries.add(entry)
            }
        }
        return entries.sortedBy { it.receivedAt }
    }

    private fun parse(id: String, value: Any?): PendingShare? = try {
        val json = JSONObject(value as String)
        PendingShare(id, json.getLong(KEY_RECEIVED_AT), json.getString(KEY_TEXT))
    } catch (_: Exception) {
        null
    }

    /** 超過を Dart が判別できる長さを残し、サロゲートペアは割らない */
    private fun truncate(text: String): String {
        if (text.length <= MAX_TEXT_LENGTH) {
            return text
        }
        val end = if (Character.isHighSurrogate(text[MAX_TEXT_LENGTH - 1])) {
            MAX_TEXT_LENGTH + 1
        } else {
            MAX_TEXT_LENGTH
        }
        return text.substring(0, end)
    }

    companion object {
        const val PREFERENCES_NAME = "incoming_share"
        const val MAX_ENTRIES = 10
        const val MAX_TEXT_LENGTH = 8193
        const val LIFETIME_MILLIS = 24 * 60 * 60 * 1000L
        private const val KEY_RECEIVED_AT = "receivedAt"
        private const val KEY_TEXT = "text"
    }
}
