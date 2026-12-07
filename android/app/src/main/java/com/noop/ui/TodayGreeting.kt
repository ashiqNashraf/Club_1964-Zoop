package com.noop.ui

import com.noop.R
import java.text.BreakIterator

/**
 * The user's own name (Club 1964): shown in the Today greeting ("Good evening, Ahmed") and while pairing
 * ("Connecting to Ahmed's strap…"). On-device only and deliberately NOT in the `.noopbak` whitelist, the
 * same as the iOS `ProfileStore.displayName` twin. Always stored already sanitised; null means no name.
 */
internal object DisplayName {
    /** Longest name kept; longer input is cut so the greeting fits one line (same 30 as iOS). */
    const val MAX_LENGTH = 30

    /**
     * Trim surrounding whitespace, keep at most [MAX_LENGTH] user-perceived characters, and map empty to
     * null. Counts grapheme clusters (as Swift's `String.prefix` does), so a cut never splits an emoji or
     * an accented letter in half.
     */
    fun sanitize(raw: String?): String? {
        val trimmed = raw?.trim().orEmpty()
        if (trimmed.isEmpty()) return null
        val it = BreakIterator.getCharacterInstance()
        it.setText(trimmed)
        var end = 0
        var count = 0
        while (count < MAX_LENGTH) {
            val next = it.next()
            if (next == BreakIterator.DONE) return trimmed
            end = next
            count++
        }
        return trimmed.substring(0, end)
    }
}

/** Which greeting the hour gets. Buckets are the ones Today always used: before 12 morning, before 17
 *  afternoon, otherwise evening. Twin of iOS `TodayGreeting`. */
internal enum class GreetingPart {
    MORNING, AFTERNOON, EVENING;

    companion object {
        fun forHour(hour: Int): GreetingPart = when {
            hour < 12 -> MORNING
            hour < 17 -> AFTERNOON
            else -> EVENING
        }
    }
}

/** "Good evening, Ahmed", or just "Good evening" when no name is set. */
internal fun todayGreeting(hour: Int, name: String?): String {
    val base = when (GreetingPart.forHour(hour)) {
        GreetingPart.MORNING -> uiString(R.string.today_greeting_morning)
        GreetingPart.AFTERNOON -> uiString(R.string.today_greeting_afternoon)
        GreetingPart.EVENING -> uiString(R.string.today_greeting_evening)
    }
    val clean = DisplayName.sanitize(name) ?: return base
    return uiString(R.string.club1964_greeting_named, base, clean)
}
