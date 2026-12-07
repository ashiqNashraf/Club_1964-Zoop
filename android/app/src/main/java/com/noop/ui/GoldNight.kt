package com.noop.ui

import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

// MARK: - Club 1964 "Gold Night" canvas (twin of StrandDesign/NightSkyBackground.swift)
//
// A navy night sky (#0A0F3C → #000327) with a cool blue bloom high on the trailing side and a warm amber
// bloom low on the leading side. Static: it reads no animation clock, so it costs one draw behind the
// scrolling content. In the light scheme the Palette tokens resolve to a pale neutral wash, so the same
// call site stays correct when a user picks Light.

/** Paints the Gold Night sky behind this layout (replaces the flat `Palette.surfaceBase` canvas). */
fun Modifier.nightSkyBackground(): Modifier = this.drawBehind {
    drawRect(Brush.verticalGradient(listOf(Palette.nightSkyTop, Palette.nightSkyBottom)))
    // A zero radius is rejected by the platform RadialGradient, so an unmeasured (0×0) box draws only the sky.
    if (size.minDimension <= 0f) return@drawBehind
    // Radial blooms stand in for the iOS blurred circles: a soft falloff from the tinted centre to clear.
    val coolRadius = size.minDimension * 0.75f
    drawRect(
        Brush.radialGradient(
            colors = listOf(Palette.nightGlowCool.copy(alpha = 0.30f), Color.Transparent),
            center = Offset(size.width + 20f, size.height * 0.18f),
            radius = coolRadius,
        ),
    )
    val warmRadius = size.minDimension * 0.95f
    drawRect(
        Brush.radialGradient(
            colors = listOf(Palette.nightGlow.copy(alpha = 0.24f), Color.Transparent),
            center = Offset(-20f, size.height * 0.92f),
            radius = warmRadius,
        ),
    )
}
