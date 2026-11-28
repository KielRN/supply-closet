package app.supplycloset

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.content.res.ColorStateList
import android.graphics.Typeface
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.PopupMenu
import android.widget.TextView
import com.google.ar.core.ArCoreApk
import com.google.ar.core.Config
import com.google.ar.core.Session
import com.google.ar.core.exceptions.*
import kotlin.math.roundToInt

class DoorwayActivity : Activity() {
    private lateinit var surface: GLSurfaceView
    private lateinit var renderer: DoorwayRenderer
    private lateinit var instructions: TextView
    private lateinit var objective: TextView
    private lateinit var confirm: Button
    private lateinit var save: Button
    private lateinit var claim: Button
    private var session: Session? = null
    private var resumed = false
    private var running = false
    private var askedToInstall = false
    private var permissionPending = false
    private var availabilityRetries = 0
    private val handler = Handler(Looper.getMainLooper())
    private val checkAgain = Runnable { startCamera() }

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        askedToInstall = state?.getBoolean("askedToInstall") ?: false
        setResult(RESULT_CANCELED, Intent().putExtra("status", "cancelled"))
        val point = intent.getFloatArrayExtra("point")
        val width = if (intent.hasExtra("width")) intent.getFloatExtra("width", 0f) else null
        renderer = DoorwayRenderer(resources.displayMetrics.density, { windowManager.defaultDisplay.rotation },
            point, width, { hud ->
                runOnUiThread {
                    if (running && !isFinishing) {
                        objective.text = when (hud.phase) {
                            ScanPhase.DOORWAY -> "01 / 03   ALIGN DOORWAY"
                            ScanPhase.SEEK_BIN -> if (point == null) "02 / 03   MARK BIN" else "02 / 03   TRACK TARGET"
                            ScanPhase.TARGET -> if (point == null) "03 / 03   BIN VERIFIED" else "03 / 03   TARGET IN VIEW"
                            ScanPhase.PAUSED -> "TRACKING PAUSED"
                        }
                        instructions.text = hud.message
                        confirm.visibility = if (hud.canConfirm) View.VISIBLE else View.GONE
                        save.visibility = if (hud.canSave) View.VISIBLE else View.GONE
                        claim.visibility = if (intent.getBooleanExtra("claimSupply", false) && point != null &&
                            hud.phase == ScanPhase.TARGET) View.VISIBLE else View.GONE
                    }
                }
            }, { (position, measuredWidth) ->
                runOnUiThread {
                    if (!isFinishing && resumed) {
                        setResult(RESULT_OK, Intent().putExtra("status", "saved")
                            .putExtra("point", position).putExtra("width", measuredWidth))
                        finish()
                    }
                }
            }, { runOnUiThread { if (resumed) finishWith("found", "Supply marked as found.") } },
            { message -> runOnUiThread { finishWith("error", message) } })
        buildView()
    }

    private fun buildView() {
        val root = FrameLayout(this)
        root.setBackgroundColor(Color.BLACK)
        root.setOnApplyWindowInsetsListener { v, insets ->
            v.setPadding(insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                insets.systemWindowInsetRight, insets.systemWindowInsetBottom)
            insets
        }
        surface = GLSurfaceView(this).apply {
            setEGLContextClientVersion(2)
            preserveEGLContextOnPause = true
            setRenderer(renderer)
            setOnTouchListener { _, e ->
                if (e.actionMasked == MotionEvent.ACTION_UP && running) {
                    val x = e.x
                    val y = e.y
                    queueEvent { renderer.tap(x, y) }
                    performClick()
                }
                true
            }
        }
        root.addView(surface, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        val header = LinearLayout(this).apply {
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(4), dp(6), dp(4), dp(6))
            setBackgroundColor(Color.argb(232, 10, 26, 37))
        }
        fun headerButton(symbol: String, description: String, action: (View) -> Unit) {
            header.addView(Button(this, null, android.R.attr.borderlessButtonStyle).apply {
                text = symbol
                textSize = 24f
                setTextColor(Color.WHITE)
                setPadding(0, 0, 0, 0)
                contentDescription = description
                setOnClickListener(action)
            }, LinearLayout.LayoutParams(dp(48), dp(48)))
        }
        headerButton("×", "Close scanner") { finish() }
        val contextLabels = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(8), 0, dp(8), 0)
        }
        contextLabels.addView(text(intent.getStringExtra("roomName").orEmpty(), 16f))
        val label = intent.getStringExtra("label").orEmpty()
        if (label.isNotBlank()) contextLabels.addView(text(label, 18f).apply {
            setTypeface(typeface, Typeface.BOLD)
        })
        header.addView(contextLabels, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        headerButton("⋮", "Scanner options") { button ->
            PopupMenu(this, button).apply {
                menu.add("Restart doorway scan")
                setOnMenuItemClickListener {
                    if (running) surface.queueEvent { renderer.reset() }
                    true
                }
                show()
            }
        }
        root.addView(header, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT, Gravity.TOP))

        val footer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(16), dp(20), dp(16))
            setBackgroundColor(Color.rgb(10, 26, 37))
        }
        objective = text("AR SCANNER", 16f).apply {
            typeface = Typeface.create("sans-serif-condensed", Typeface.BOLD)
            letterSpacing = 0.1f
            setTextColor(Color.rgb(132, 248, 213))
            setPadding(0, 0, 0, dp(6))
        }
        footer.addView(objective)
        instructions = text("Checking doorway tracking support…", 18f)
        footer.addView(instructions)
        fun button(label: String, action: () -> Unit): Button {
            return Button(this).apply {
                text = label
                isAllCaps = false
                textSize = 17f
                setTextColor(Color.rgb(19, 49, 45))
                backgroundTintList = ColorStateList.valueOf(Color.rgb(166, 235, 217))
                minHeight = dp(52)
                minWidth = dp(48)
                setOnClickListener { action() }
                footer.addView(this, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply {
                    topMargin = dp(8)
                })
            }
        }
        confirm = button("Confirm") { surface.queueEvent { renderer.confirm() } }
        save = button("Save bin") { surface.queueEvent { renderer.save() } }
        claim = button("Found it") { surface.queueEvent { renderer.confirmFound() } }
        claim.visibility = View.GONE
        confirm.visibility = View.GONE
        save.visibility = View.GONE
        root.addView(footer, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT, Gravity.BOTTOM))
        setContentView(root)
    }

    private fun text(value: String, size: Float) = TextView(this).apply {
        text = value
        textSize = size
        setTextColor(Color.WHITE)
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).roundToInt()

    override fun onResume() {
        super.onResume()
        resumed = true
        availabilityRetries = 0
        startCamera()
    }

    private fun startCamera() {
        if (!resumed || running || isFinishing || permissionPending) return
        try {
            if (session == null) {
                val apk = ArCoreApk.getInstance()
                val availability = apk.checkAvailability(this)
                if (availability.isTransient && availabilityRetries++ < 40) {
                    handler.postDelayed(checkAgain, 250)
                    return
                }
                if (availability.isUnsupported) {
                    finishWith("unavailable", "This phone does not support ARCore doorway tracking.")
                    return
                }
                if (!availability.isSupported) {
                    finishWith("error", "Google Play Services for AR could not verify support. Check your connection and retry.")
                    return
                }
                if (apk.requestInstall(this, !askedToInstall) == ArCoreApk.InstallStatus.INSTALL_REQUESTED) {
                    askedToInstall = true
                    return
                }
                if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                    permissionPending = true
                    requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION)
                    return
                }
                val newSession = Session(this)
                session = newSession
                newSession.configure(Config(newSession).apply {
                    focusMode = Config.FocusMode.AUTO
                    planeFindingMode = Config.PlaneFindingMode.HORIZONTAL_AND_VERTICAL
                    if (newSession.isDepthModeSupported(Config.DepthMode.AUTOMATIC)) depthMode = Config.DepthMode.AUTOMATIC
                })
            }
            val active = session ?: return
            active.resume()
            running = true
            renderer.session = active
            surface.onResume()
        } catch (e: Exception) {
            val message = when (e) {
                is UnavailableDeviceNotCompatibleException -> "This phone does not support ARCore doorway tracking."
                is UnavailableUserDeclinedInstallationException -> "Install Google Play Services for AR to use doorway tracking."
                is UnavailableApkTooOldException, is UnavailableArcoreNotInstalledException ->
                    "Install or update Google Play Services for AR to use doorway tracking."
                is UnavailableSdkTooOldException -> "Update SupplyCloset to use this version of Google Play Services for AR."
                is CameraNotAvailableException -> "The camera is busy. Close other camera apps and try again."
                is SecurityException -> "Enable camera access in Android settings to use doorway tracking."
                else -> "The ARCore doorway session could not start. Try again."
            }
            finishWith(if (e is UnavailableDeviceNotCompatibleException) "unavailable" else "error", message)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != CAMERA_PERMISSION) return
        permissionPending = false
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) startCamera()
        else finishWith("error", "Camera permission is needed for doorway tracking. You can enable it in Android settings.")
    }

    override fun onSaveInstanceState(state: Bundle) {
        super.onSaveInstanceState(state)
        state.putBoolean("askedToInstall", askedToInstall)
    }

    override fun onPause() {
        resumed = false
        handler.removeCallbacks(checkAgain)
        renderer.session = null
        if (isFinishing) surface.queueEvent { renderer.close() }
        surface.onPause() // Wait for frame processing before pausing the session.
        if (running) session?.pause()
        running = false
        super.onPause()
    }

    override fun onDestroy() {
        val released = session
        session = null
        // Closing a paused native session may block for several seconds.
        if (released != null) Thread { released.close() }.start()
        super.onDestroy()
    }

    private fun finishWith(status: String, message: String) {
        if (isFinishing) return
        setResult(RESULT_OK, Intent().putExtra("status", status).putExtra("message", message))
        finish()
    }

    companion object {
        private const val CAMERA_PERMISSION = 6703
    }
}
