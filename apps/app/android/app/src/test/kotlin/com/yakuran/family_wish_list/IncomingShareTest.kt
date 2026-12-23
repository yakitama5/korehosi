package com.yakuran.family_wish_list

import android.app.Application
import android.content.Context
import android.content.Intent
import android.text.SpannableString
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35], application = Application::class)
class IncomingShareTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private var now = 1_000_000_000_000L
    private val store = IncomingShareStore(context)
    private val handler = IncomingShareIntentHandler(store) { now }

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
