package app.supplycloset

import com.google.ar.core.Pose
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.sqrt

/** ARCore world distances and all persisted room coordinates are in metres. */
internal data class DoorVec(val x: Float, val y: Float, val z: Float) {
    operator fun plus(v: DoorVec) = DoorVec(x + v.x, y + v.y, z + v.z)
    operator fun minus(v: DoorVec) = DoorVec(x - v.x, y - v.y, z - v.z)
    operator fun times(k: Float) = DoorVec(x * k, y * k, z * k)
    fun dot(v: DoorVec) = x * v.x + y * v.y + z * v.z
    fun cross(v: DoorVec) = DoorVec(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x)
    fun length() = sqrt(dot(this))
    fun unit() = this * (1f / length())
    fun array() = floatArrayOf(x, y, z)

    companion object {
        fun from(a: FloatArray) = DoorVec(a[0], a[1], a[2])
    }
}

internal data class SightLine(val eye: DoorVec, val direction: DoorVec) {
    /** Intersection of two independently observed rays. Pure camera rotation provides no depth. */
    fun intersect(other: SightLine): DoorVec? {
        val offset = other.eye - eye
        val cosine = direction.dot(other.direction)
        val sinSquared = 1f - cosine * cosine
        if (sinSquared < 0.0006f || offset.cross(direction).length() < 0.075f) return null
        val near = (offset.dot(direction) - cosine * offset.dot(other.direction)) / sinSquared
        val far = near * cosine - offset.dot(other.direction)
        if (near !in 0.25f..7f || far !in 0.25f..7f) return null
        val a = eye + direction * near
        val b = other.eye + other.direction * far
        return if ((a - b).length() <= 0.035f) (a + b) * 0.5f else null
    }
}

internal data class DoorBasis(val pose: Pose, val width: Float) {
    fun world(local: DoorVec) = DoorVec.from(pose.transformPoint(local.array()))
    fun local(world: DoorVec) = DoorVec.from(pose.inverse().transformPoint(world.array()))

    fun matchesWidth(saved: Float?) = saved == null ||
        (saved.isFinite() && abs(width - saved) <= max(0.07f, saved * 0.075f).coerceAtMost(0.13f))

    companion object {
        fun from(left: DoorVec, right: DoorVec): DoorBasis? {
            val difference = right - left
            val horizontal = DoorVec(difference.x, 0f, difference.z)
            val width = horizontal.length()
            if (width !in 0.57f..2.5f || abs(difference.y) > 0.08f) return null
            // At confirmation +X points along the lintel to the right, +Y up and +Z into the room.
            val halfYaw = atan2(-horizontal.z, horizontal.x) / 2f
            val origin = (left + right) * 0.5f
            val pose = Pose(origin.array(), floatArrayOf(0f, sin(halfYaw), 0f, cos(halfYaw)))
            return DoorBasis(pose, width)
        }
    }
}

/** Camera-local coordinates use +X to the display's right, +Y up and -Z forward. */
internal fun turnTowardBin(cameraTarget: DoorVec): String {
    val (x, y, z) = cameraTarget
    return when {
        z > 0 && abs(x) < z * 0.2f -> "Turn around slowly toward the saved bin."
        z <= 0 && abs(y) > abs(x) -> if (y > 0) "Tilt up toward the bin." else "Tilt down toward the bin."
        x < 0 -> "Turn left toward the bin."
        else -> "Turn right toward the bin."
    }
}
