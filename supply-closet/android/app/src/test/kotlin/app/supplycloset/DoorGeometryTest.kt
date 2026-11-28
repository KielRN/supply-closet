package app.supplycloset

import com.google.ar.core.Anchor
import com.google.ar.core.Camera
import com.google.ar.core.Frame
import com.google.ar.core.Pose
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import org.junit.Assert.*
import org.junit.Test

class DoorGeometryTest {
    private class TestAnchor(var currentPose: Pose) : Anchor() {
        var state = TrackingState.TRACKING
        override fun getTrackingState() = state
        override fun getPose() = currentPose
        override fun detach() { state = TrackingState.STOPPED }
    }

    @Test fun binOnSideWallUsesLiveDoorwayAnchorAfterTurningAway() {
        val calibration = DoorBasis.from(DoorVec(-0.5f, 2f, 0f), DoorVec(0.5f, 2f, 0f))!!
        val anchor = TestAnchor(calibration.pose)
        val door = ConfirmedDoorway(anchor, calibration.width)
        // Inside the room looking right along +X. Both door corners are outside the camera view.
        val eye = DoorVec(1f, 1.5f, 2f)
        val forward = DoorVec(1f, 0f, 0f)
        for (x in listOf(-0.5f, 0.5f)) {
            assertTrue((DoorVec(x, 2f, 0f) - eye).dot(forward) < 0f)
        }
        val bin = eye + forward * 2f
        val saved = door.currentBasis().local(bin)
        assertArrayEquals(floatArrayOf(3f, -0.5f, 2f), saved.array(), 0.001f)

        // After ARCore refines its world space, the same local bin follows the tracked anchor.
        val correction = Pose(floatArrayOf(4f, 1f, 7f), floatArrayOf(0f, 0.70710677f, 0f, 0.70710677f))
        anchor.currentPose = correction.compose(calibration.pose)
        assertArrayEquals(correction.transformPoint(bin.array()), door.currentBasis().world(saved).array(), 0.001f)
    }

    @Test fun confirmedDoorwayCanRecoverFromCameraOrAnchorPauses() {
        val anchor = TestAnchor(Pose.IDENTITY)
        val door = ConfirmedDoorway(anchor, 1f)
        assertEquals(TrackingState.PAUSED, door.trackingState(TrackingState.PAUSED))
        anchor.state = TrackingState.PAUSED
        assertEquals(TrackingState.PAUSED, door.trackingState(TrackingState.TRACKING))
        anchor.state = TrackingState.TRACKING
        assertEquals(TrackingState.TRACKING, door.trackingState(TrackingState.TRACKING))
        assertEquals(TrackingState.STOPPED, door.trackingState(TrackingState.STOPPED))
        anchor.state = TrackingState.STOPPED
        assertEquals(TrackingState.STOPPED, door.trackingState(TrackingState.PAUSED))
    }

    @Test fun trackerHidesActionsAndKeepsTheSameLockDuringAPause() {
        val anchor = TestAnchor(Pose.IDENTITY)
        val tracker = DoorTracker(ConfirmedDoorway(anchor, 1f))
        val session = object : Session() {}
        var cameraState = TrackingState.PAUSED
        val camera = object : Camera() { override fun getTrackingState() = cameraState }
        val frame = object : Frame() { override fun getCamera(): Camera = camera }
        fun update() = tracker.update(session, frame, 480, 800, null, null, confirmRequested = true)

        tracker.tap(80f, 160f)
        val paused = update()
        assertTrue(paused.points.isEmpty())
        assertFalse(paused.canConfirm)
        assertFalse(paused.canSave)
        assertNull(tracker.save())
        assertEquals(TrackingState.TRACKING, anchor.state)
        cameraState = TrackingState.TRACKING
        anchor.state = TrackingState.PAUSED
        assertEquals(paused, update())
        cameraState = TrackingState.STOPPED
        assertTrue(update().message.contains("lost"))
        assertEquals(TrackingState.STOPPED, anchor.state)
    }

    @Test fun reopeningFromADifferentSessionRestoresTheSameBin() {
        val first = DoorBasis.from(DoorVec(-0.5f, 2f, 0f), DoorVec(0.5f, 2f, 0f))!!
        val second = DoorBasis.from(DoorVec(4f, 3f, 7.5f), DoorVec(4f, 3f, 6.5f))!!
        val saved = first.local(DoorVec(1.25f, 1.5f, 3f))
        assertArrayEquals(floatArrayOf(1.25f, -0.5f, 3f), saved.array(), 0.001f)
        assertArrayEquals(floatArrayOf(7f, 2.5f, 5.75f), second.world(saved).array(), 0.001f)
        assertTrue(second.matchesWidth(first.width))
        assertFalse(second.matchesWidth(1.4f))
    }

    @Test fun triangulationNeedsLateralMotionAndConsistentRays() {
        val target = DoorVec(0.5f, 1.5f, -2f)
        fun ray(eye: DoorVec, aim: DoorVec) = SightLine(eye, (aim - eye).unit())
        val a = ray(DoorVec(0f, 1f, 0f), target)
        val b = ray(DoorVec(0.3f, 1f, 0f), target)
        assertArrayEquals(target.array(), a.intersect(b)!!.array(), 0.001f)
        assertNull(a.intersect(a))
        assertNull(a.intersect(ray(b.eye, target + DoorVec(0f, 0.4f, 0f))))
    }

    @Test fun offscreenFinderCuesFollowTheCameraAxes() {
        assertEquals("Turn left toward the bin.", turnTowardBin(DoorVec(-2f, 0f, 0f)))
        assertEquals("Turn right toward the bin.", turnTowardBin(DoorVec(2f, 0f, 0f)))
        assertEquals("Turn around slowly toward the saved bin.", turnTowardBin(DoorVec(0f, 0f, 2f)))
        assertEquals("Tilt down toward the bin.", turnTowardBin(DoorVec(0f, -2f, -1f)))
        assertEquals("Tilt up toward the bin.", turnTowardBin(DoorVec(0f, 2f, -1f)))
    }
}
