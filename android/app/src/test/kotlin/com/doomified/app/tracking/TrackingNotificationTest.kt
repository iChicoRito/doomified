package com.doomified.app.tracking

import org.junit.Assert.assertEquals
import org.junit.Test

class TrackingNotificationTest {
    @Test
    fun textShowsPausedActiveSessionOrIdle() {
        assertEquals("Tracking paused", TrackingNotification.textFor(false, "Instagram", 4))
        assertEquals("Tracking Instagram · 6 swipes", TrackingNotification.textFor(true, "Instagram", 6))
        assertEquals("Tracking TikTok · 0 swipes", TrackingNotification.textFor(true, "TikTok", null))
        assertEquals(TrackingNotification.IDLE_TEXT, TrackingNotification.textFor(true, null, null))
    }
}
