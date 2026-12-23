package com.yakuran.family_wish_list

import android.app.Application
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.text.SpannableString
import androidx.test.core.app.ApplicationProvider
import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35], application = Application::class)
class IncomingShareTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private var now = 1_000_000_000_000L
    private val store = IncomingShareStore(context)
    private val handler =
        IncomingShareIntentHandler(context, store, { it.run() }) { now }

    @Before
    fun setUp() = store.clear()

    private fun share(text: CharSequence? = "https://example.com") =
        Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            text?.let { putExtra(Intent.EXTRA_TEXT, it) }
        }

    private fun texts() = store.pending(now).map { it.text }

    @Test
    fun savesSharedText() {
        assertTrue(handler.handle(share()))

        val entry = store.pending(now).single()
        assertEquals("https://example.com", entry.text)
        assertEquals(now, entry.receivedAt)
    }

    @Test
    fun savesCharSequence() {
        handler.handle(share(SpannableString("styled")))

        assertEquals(listOf("styled"), texts())
    }

    @Test
    fun ignoresOtherIntents() {
        for (intent in listOf(
            null,
            share().setType("text/html"),
            // 画像の種類で、画像の添付がない
            share().setType("image/png"),
            share().setAction(Intent.ACTION_SEND_MULTIPLE),
            share().setAction(Intent.ACTION_VIEW),
            share().addFlags(Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY),
            share(null),
        )) {
            assertFalse(handler.handle(intent))
        }
        assertEquals(emptyList<String>(), texts())
    }

    @Test
    fun handlesAnIntentOnce() {
        val intent = share()

        assertTrue(handler.handle(intent))
        assertFalse(handler.handle(intent))

        assertEquals(1, texts().size)
    }

    @Test
    fun keepsTheExcessDetectable() {
        handler.handle(share("a".repeat(8193)))
        now += 1
        handler.handle(share("b".repeat(9000)))
        now += 1
        // 上限の位置をまたぐサロゲートペアは割らない
        handler.handle(share("c".repeat(8192) + "\uD83D\uDE00" + "c"))

        assertEquals(listOf(8193, 8193, 8194), texts().map { it.length })
        assertTrue(texts()[2].endsWith("\uD83D\uDE00"))
    }

    @Test
    fun survivesAnotherInstance() {
        handler.handle(share())

        assertEquals(1, IncomingShareStore(context).pending(now).size)
    }

    @Test
    fun removesAckedAndClearedEntries() {
        handler.handle(share("a"))
        now += 1
        handler.handle(share("b"))

        store.ack(store.pending(now).first().id)
        store.ack("unknown")
        assertEquals(listOf("b"), texts())

        store.clear()
        assertEquals(emptyList<String>(), texts())
    }

    @Test
    fun dropsExpiredEntries() {
        handler.handle(share())

        now += IncomingShareStore.LIFETIME_MILLIS
        assertEquals(1, texts().size)
        now += 1
        assertEquals(emptyList<String>(), texts())
    }

    @Test
    fun keepsTheNewestTenInReceivedOrder() {
        repeat(12) {
            handler.handle(share("$it"))
            now += 1
        }

        assertEquals((2..11).map { "$it" }, texts())
    }

    private val imageUri = Uri.parse("content://com.example.photos/1")

    private fun shareImage(uri: Uri = imageUri) =
        Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
        }

    private fun provide(stream: InputStream, uri: Uri = imageUri) =
        shadowOf(context.contentResolver).registerInputStream(uri, stream)

    private fun files() =
        File(context.filesDir, IncomingShareStore.DIRECTORY_NAME).list().orEmpty()

    @Test
    fun copiesTheImageBeforeNotifying() {
        provide(ByteArrayInputStream(byteArrayOf(1, 2, 3)))
        var copied: Int? = null

        assertTrue(handler.handle(shareImage()) { copied = store.pending(now).size })

        val entry = store.pending(now).single()
        assertEquals(1, copied)
        assertTrue(entry.isImage)
        assertNull(entry.imageError)
        assertEquals(3L, File(entry.imagePath!!).length())
    }

    @Test
    fun rejectsTenMebibytes() {
        val limit = IncomingShareIntentHandler.MAX_IMAGE_BYTES.toInt()
        provide(ByteArrayInputStream(ByteArray(limit)))

        handler.handle(shareImage())

        val entry = store.pending(now).single()
        assertEquals("too_large", entry.imageError)
        assertNull(entry.imagePath)
        assertEquals(0, files().size)
    }

    @Test
    fun acceptsOneByteLessThanTenMebibytes() {
        val limit = IncomingShareIntentHandler.MAX_IMAGE_BYTES.toInt()
        provide(ByteArrayInputStream(ByteArray(limit - 1)))

        handler.handle(shareImage())

        assertNull(store.pending(now).single().imageError)
    }

    @Test
    fun leavesNothingWhenReadingFails() {
        provide(object : InputStream() {
            private var count = 0

            override fun read(): Int =
                if (count++ < 100) 1 else throw IOException("broken")
        })

        handler.handle(shareImage())

        assertEquals("unreadable", store.pending(now).single().imageError)
        assertEquals(0, files().size)
    }

    private val copies = mutableListOf<Runnable>()
    private val timeouts = mutableListOf<Runnable>()

    private fun delayedHandler() = IncomingShareIntentHandler(
        context,
        store,
        { copies.add(it) },
        { _, task -> timeouts.add(task) },
    ) { now }

    @Test
    fun returnsOtherSharesWhileCopying() {
        provide(ByteArrayInputStream(byteArrayOf(1)))
        delayedHandler().handle(shareImage())
        handler.handle(share())

        assertEquals(listOf("https://example.com"), texts())

        copies.single().run()
        timeouts.single().run()

        assertEquals(2, store.pending(now).size)
        assertNull(store.pending(now).single { it.isImage }.imageError)
    }

    @Test
    fun givesUpACopyThatDoesNotFinish() {
        provide(ByteArrayInputStream(byteArrayOf(1)))
        var stored = 0
        delayedHandler().handle(shareImage()) { stored++ }

        timeouts.single().run()
        copies.single().run()

        assertEquals("unreadable", store.pending(now).single().imageError)
        assertEquals(1, stored)
        assertEquals(0, files().size)
    }

    @Test
    fun doesNotStoreACopyStartedBeforeClearing() {
        provide(ByteArrayInputStream(byteArrayOf(1)))
        var stored = 0
        delayedHandler().handle(shareImage()) { stored++ }

        store.clear()
        copies.single().run()

        assertEquals(emptyList<PendingShare>(), store.pending(now))
        assertEquals(0, stored)
        assertEquals(0, files().size)
    }

    @Test
    fun ignoresFilesAndOwnProviders() {
        for (uri in listOf(
            Uri.parse("file:///data/data/${context.packageName}/shared_prefs/a.xml"),
            Uri.parse("content://${context.packageName}.provider/a"),
            Uri.parse("content://0@${context.packageName}.provider/a"),
        )) {
            assertFalse(handler.handle(shareImage(uri)))
        }
        assertEquals(emptyList<String>(), texts())
    }

    @Test
    fun removesImageFilesWithEntries() {
        provide(ByteArrayInputStream(byteArrayOf(1)))
        handler.handle(shareImage())
        store.ack(store.pending(now).single().id)
        assertEquals(0, files().size)

        provide(ByteArrayInputStream(byteArrayOf(1)))
        handler.handle(shareImage())
        store.clear()
        assertEquals(0, files().size)
    }

    @Test
    fun appearsInTheShareSheetWithTheAppName() {
        val intent = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .setPackage(context.packageName)
        val packageManager = context.packageManager

        val info = packageManager.queryIntentActivities(intent, 0).single()

        assertNotNull(info.activityInfo)
        assertEquals(MainActivity::class.java.name, info.activityInfo.name)
        assertEquals(context.getString(R.string.app_name), info.loadLabel(packageManager))
        assertEquals(context.applicationInfo.icon, info.activityInfo.iconResource)
    }
}
