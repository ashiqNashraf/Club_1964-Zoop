package com.noop.ai

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Pins the Anthropic request/response shaping. Swift twin: `AnthropicClientWireTests`. */
class AnthropicWireTest {

    @Test
    fun replyTextSkipsThinkingBlocks() {
        val body = JSONObject(
            """{"content":[{"type":"thinking","thinking":""},{"type":"text","text":"Hello "},{"type":"text","text":"there"}]}"""
        )
        assertEquals("Hello there", AiCoach.anthropicReplyText(body))
    }

    @Test
    fun replyTextEmptyWhenNoTextBlocks() {
        assertEquals("", AiCoach.anthropicReplyText(JSONObject("""{"content":[{"type":"thinking","thinking":""}]}""")))
        assertEquals("", AiCoach.anthropicReplyText(JSONObject("{}")))
    }

    @Test
    fun wireMessagesOpensWithUserTurnAfterBrief() {
        val wire = AiCoach.anthropicWireMessages(
            listOf(ChatMsg(role = "assistant", text = "Today's brief"), ChatMsg(role = "user", text = "Why?"))
        )
        assertEquals(3, wire.length())
        assertEquals("user", wire.getJSONObject(0).getString("role"))
        assertEquals(AiCoach.ANTHROPIC_BRIEF_OPENER, wire.getJSONObject(0).getString("content"))
        assertEquals("assistant", wire.getJSONObject(1).getString("role"))
        assertEquals("Why?", wire.getJSONObject(2).getString("content"))
    }

    @Test
    fun wireMessagesMergesRepeatedRolesAndDropsEmpty() {
        val wire = AiCoach.anthropicWireMessages(
            listOf(
                ChatMsg(role = "user", text = "a"),
                ChatMsg(role = "user", text = "b"),
                ChatMsg(role = "assistant", text = "  "),
                ChatMsg(role = "assistant", text = "c"),
            )
        )
        assertEquals(2, wire.length())
        assertEquals("a\n\nb", wire.getJSONObject(0).getString("content"))
        assertEquals("c", wire.getJSONObject(1).getString("content"))
    }

    @Test
    fun retiredModelsAreNotOffered() {
        assertTrue(AiProvider.retiredModels.intersect(AiProvider.ANTHROPIC.models.toSet()).isEmpty())
        assertFalse(AiProvider.ANTHROPIC.defaultModel in AiProvider.retiredModels)
    }
}
