package com.yakuran.family_wish_list

import android.content.Context
import android.content.SharedPreferences
import java.io.File
import java.util.UUID
import org.json.JSONObject

/** 保留している受信。画像は [imagePath] か [imageError] を持つ。 */
data class PendingShare(
    val id: String,
    val receivedAt: Long,
    val text: String,
    val isImage: Boolean = false,
    val imagePath: String? = null,
    val imageError: String? = null,
)

/**
 * 共有された内容を Flutter が受け取るまで保持する。
 *
 * 契約は documents/adr/0001-external-share-receiving.md を参照。
 */
class IncomingShareStore(context: Context) {
    private val preferences: SharedPreferences =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
    private val directory = File(context.filesDir, DIRECTORY_NAME)

    fun add(text: String, now: Long) =
        put(UUID.randomUUID().toString(), text, now) {}

    /** 画像のコピー先。[beginCopy] の後に書き込む。 */
    fun imageFile(id: String): File {
        directory.mkdirs()
        return File(directory, id)
    }

    /** コピー中のファイルを掃除の対象から外し、[finishCopy] に渡す値を返す */
    fun beginCopy(id: String): Int = synchronized(LOCK) {
        copying.add(id)
        generation
    }

    /** コピーの結果を保留にする。開始後に [clear] した場合は残さず false。 */
    fun finishCopy(
        id: String,
        startedAt: Int,
        text: String,
        now: Long,
        error: String?,
    ): Boolean = synchronized(LOCK) {
        copying.remove(id)
        if (startedAt != generation || error != null) {
            discardImage(id)
        }
        if (startedAt != generation) {
            return@synchronized false
        }
        put(id, text, now) {
            it.put(KEY_IS_IMAGE, true)
            if (error != null) {
                it.put(KEY_IMAGE_ERROR, error)
            }
        }
        true
    }

    fun discardImage(id: String) {
        File(directory, id).delete()
    }

    private fun put(
        id: String,
        text: String,
        now: Long,
        extra: (JSONObject) -> Unit,
    ) = synchronized(LOCK) {
        val editor = preferences.edit()
        val entries = prune(editor, now)
        // 追加する1件を含めて上限に収める
        entries.take((entries.size - MAX_ENTRIES + 1).coerceAtLeast(0))
            .forEach { remove(editor, it.id) }
        val value = JSONObject()
            .put(KEY_RECEIVED_AT, now)
            .put(KEY_TEXT, truncate(text))
        extra(value)
        editor.putString(id, value.toString()).commit()
        Unit
    }

    /** 受信時刻の昇順。保留にもコピー中にもないファイルは削除する。 */
    fun pending(now: Long): List<PendingShare> = synchronized(LOCK) {
        val editor = preferences.edit()
        val entries = prune(editor, now)
        editor.commit()
        val ids = entries.map { it.id }.toSet()
        directory.listFiles()
            ?.filter { it.name !in ids && it.name !in copying }
            ?.forEach { it.delete() }
        entries
    }

    fun ack(id: String) = synchronized(LOCK) {
        // 保留にあるIDだけを、ファイル名として使う
        if (preferences.contains(id)) {
            val editor = preferences.edit()
            remove(editor, id)
            editor.commit()
        }
    }

    fun clear() = synchronized(LOCK) {
        generation++
        preferences.edit().clear().commit()
        directory.deleteRecursively()
        Unit
    }

    private fun remove(editor: SharedPreferences.Editor, id: String) {
        editor.remove(id)
        File(directory, id).delete()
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
                remove(editor, id)
            } else {
                entries.add(entry)
            }
        }
        return entries.sortedBy { it.receivedAt }
    }

    private fun parse(id: String, value: Any?): PendingShare? = try {
        val json = JSONObject(value as String)
        val isImage = json.optBoolean(KEY_IS_IMAGE)
        val error = if (json.has(KEY_IMAGE_ERROR)) {
            json.getString(KEY_IMAGE_ERROR)
        } else {
            null
        }
        PendingShare(
            id = id,
            receivedAt = json.getLong(KEY_RECEIVED_AT),
            text = json.getString(KEY_TEXT),
            isImage = isImage,
            imagePath = if (isImage && error == null) {
                File(directory, id).absolutePath
            } else {
                null
            },
            imageError = error,
        )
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
        const val DIRECTORY_NAME = "incoming_share"
        const val MAX_ENTRIES = 10
        const val MAX_TEXT_LENGTH = 8193
        const val LIFETIME_MILLIS = 24 * 60 * 60 * 1000L
        private const val KEY_RECEIVED_AT = "receivedAt"
        private const val KEY_TEXT = "text"
        private const val KEY_IS_IMAGE = "isImage"
        private const val KEY_IMAGE_ERROR = "imageError"
        private val LOCK = Any()

        // 同じファイルを扱うため、インスタンス間で共有する
        private val copying = mutableSetOf<String>()
        private var generation = 0
    }
}
