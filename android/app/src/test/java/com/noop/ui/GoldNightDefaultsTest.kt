package com.noop.ui

import android.content.Context
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/**
 * Club 1964 "Gold Night" defaults and helpers, pure (plain JVM). Twin of the iOS GoldNightThemeTests,
 * TodayGreetingTests and ProfileDisplayNameTests.
 */
class GoldNightDefaultsTest {

    @Test
    fun `a fresh install resolves to the Gold Night defaults`() {
        assertEquals(AccentColor.GOLD, AccentColor.DEFAULT)
        assertEquals(AccentColor.GOLD, AccentColor.fromStorage(null))
        assertEquals(AccentColor.GOLD, AccentColor.fromStorage("nonsense"))
        assertEquals(AppearanceMode.DARK, AppearanceMode.fromStorage(null))
        assertEquals(AppearanceMode.DARK, AppearanceMode.fromStorage("nonsense"))
        assertFalse(NoopPrefs.DEFAULT_SHOW_DAY_CYCLE_BACKGROUND)
        assertEquals(ThemePreset.GOLD_NIGHT, ThemePreset.selectable.first())
    }

    @Test
    fun `the stored values the users already have still resolve`() {
        assertEquals(AccentColor.MINT, AccentColor.fromStorage("mint"))
        assertEquals(AppearanceMode.SYSTEM, AppearanceMode.fromStorage("system"))
        assertEquals(AppearanceMode.LIGHT, AppearanceMode.fromStorage("light"))
    }

    @Test
    fun `fresh install prefs match the Gold Night preset and old presets keep their recipes`() {
        assertEquals(ThemePreset.GOLD_NIGHT,
            ThemePreset.matching(AccentColor.GOLD, ChartStyle.TITANIUM, backdrop = false, cardOpacity = 100))
        assertEquals(ThemePreset.MINT,
            ThemePreset.matching(AccentColor.MINT, ChartStyle.TITANIUM, backdrop = true, cardOpacity = 100))
        assertTrue(ThemePreset.selectable.contains(ThemePreset.MINT))
    }

    @Test
    fun `greeting buckets match Today's hours`() {
        assertEquals(GreetingPart.MORNING, GreetingPart.forHour(0))
        assertEquals(GreetingPart.MORNING, GreetingPart.forHour(11))
        assertEquals(GreetingPart.AFTERNOON, GreetingPart.forHour(12))
        assertEquals(GreetingPart.AFTERNOON, GreetingPart.forHour(16))
        assertEquals(GreetingPart.EVENING, GreetingPart.forHour(17))
        assertEquals(GreetingPart.EVENING, GreetingPart.forHour(23))
    }

    @Test
    fun `display names are trimmed, capped and blank means none`() {
        assertNull(DisplayName.sanitize(null))
        assertNull(DisplayName.sanitize(""))
        assertNull(DisplayName.sanitize("   \n "))
        assertEquals("Ahmed", DisplayName.sanitize("  Ahmed \n"))
        assertEquals("a".repeat(DisplayName.MAX_LENGTH), DisplayName.sanitize("a".repeat(DisplayName.MAX_LENGTH + 12)))
        assertEquals("a".repeat(DisplayName.MAX_LENGTH), DisplayName.sanitize("a".repeat(DisplayName.MAX_LENGTH)))
    }

    @Test
    fun `the cap counts characters, so an emoji is never cut in half`() {
        // 29 letters then a two-unit emoji: exactly 30 characters, kept whole.
        val name = "b".repeat(29) + "😀"
        assertEquals(name, DisplayName.sanitize(name))
        // One more emoji goes past the cap and is dropped whole, never as a lone surrogate.
        assertEquals(name, DisplayName.sanitize(name + "😀"))
    }

    /** A user who picks Light must get readable title gold and data hues: every light value is darker. */
    @Test
    fun `light values are darker than dark ones`() {
        val original = Palette.active
        try {
            Palette.active = DarkTokens
            val dark = listOf(Palette.titleGold, Palette.dataEffort, Palette.dataSleep, Palette.dataHRV)
            Palette.active = LightTokens
            val light = listOf(Palette.titleGold, Palette.dataEffort, Palette.dataSleep, Palette.dataHRV)
            for ((l, d) in light.zip(dark)) {
                assertTrue("$l should be darker than $d", l.red + l.green + l.blue < d.red + d.green + d.blue)
            }
        } finally {
            Palette.active = original
        }
    }
}

/** The name round-trips through the profile store, sanitised, and clearing it removes the key. */
@RunWith(RobolectricTestRunner::class)
class ProfileDisplayNameTest {

    private val context: Context get() = RuntimeEnvironment.getApplication()

    @After
    fun clear() {
        ProfileStore.from(context).displayName = null
    }

    @Test
    fun `a name is stored trimmed and read back`() {
        val store = ProfileStore.from(context)
        assertNull(store.displayName)
        store.displayName = "  Ahmed  "
        assertEquals("Ahmed", ProfileStore.from(context).displayName)
    }

    @Test
    fun `a blank name clears the stored key`() {
        val store = ProfileStore.from(context)
        store.displayName = "Ahmed"
        store.displayName = "   "
        assertNull(store.displayName)
        val prefs = context.getSharedPreferences(ProfileStore.PREFS, Context.MODE_PRIVATE)
        assertFalse(prefs.contains(ProfileStore.KEY_DISPLAY_NAME))
    }
}
