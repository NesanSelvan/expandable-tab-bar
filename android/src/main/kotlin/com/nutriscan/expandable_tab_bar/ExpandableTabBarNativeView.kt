package com.nutriscan.expandable_tab_bar

import android.animation.AnimatorSet
import android.animation.ValueAnimator
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.View
import android.widget.FrameLayout
import android.widget.GridLayout
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView

data class TabItemData(
    val codePoint: Int?,
    val activeCodePoint: Int?,
    val fontFamily: String?,
    val fontPackage: String?,
    val label: String?
)

data class GridItemData(
    val codePoint: Int?,
    val fontFamily: String?,
    val fontPackage: String?,
    val label: String
)

data class BarStyle(
    var backgroundColor: Int = 0xCC1C1C1E.toInt(),
    var activeTabBgColor: Int = 0xFF3A3A3C.toInt(),
    var inactiveIconColor: Int = 0xFF8E8E93.toInt(),
    var activeIconColor: Int = 0xFFFFFFFF.toInt(),
    var toggleIconColor: Int = 0xFFFFFFFF.toInt(),
    var toggleBgColor: Int = 0xFF3A3A3C.toInt(),
    var gridIconBgColor: Int = 0xFF2C2C2E.toInt(),
    var gridLabelColor: Int = 0xFF8E8E93.toInt(),
    var gridIconColor: Int = 0xFFFFFFFF.toInt(),
    var enableGlossy: Boolean = true,
    var collapsedRadius: Float = 30f,
    var expandedRadius: Float = 22f,
    var gridItemRadius: Float = 16f,
    var gridColumns: Int = 4,
    var animationDurationMs: Long = 350,
    var togglePosition: String = "right",
    var enableHaptic: Boolean = true
)

/** Renders an icon from a font codepoint. */
private class FontIconView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        textAlign = Paint.Align.CENTER
    }
    var codePoint: Int = 0
    var iconColor: Int = Color.WHITE
    var iconSizeDp: Float = 24f
    var typeface: Typeface? = null

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (codePoint == 0) return
        paint.color = iconColor
        paint.textSize = TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP, iconSizeDp, resources.displayMetrics
        )
        paint.typeface = typeface ?: Typeface.DEFAULT
        val text = String(Character.toChars(codePoint))
        val x = width / 2f
        val y = height / 2f - (paint.descent() + paint.ascent()) / 2f
        canvas.drawText(text, x, y, paint)
    }
}

/**
 * Simulates Apple's Liquid Glass effect on Android.
 * Multi-layer: specular top highlight + radial light refraction + bottom reflection.
 */
private class LiquidGlassOverlay(context: Context) : View(context) {
    private val specularPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val refractionPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val edgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 1.5f
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        if (w == 0f || h == 0f) return

        // Layer 1: Vertical specular — bright top edge fading down
        specularPaint.shader = LinearGradient(
            0f, 0f, 0f, h,
            intArrayOf(
                Color.argb(45, 255, 255, 255),  // bright top edge
                Color.argb(15, 255, 255, 255),  // upper glow
                Color.argb(0, 0, 0, 0),         // transparent middle
                Color.argb(3, 255, 255, 255),   // subtle bottom reflection
                Color.argb(10, 255, 255, 255),  // bottom edge light
            ),
            floatArrayOf(0f, 0.12f, 0.5f, 0.88f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h, specularPaint)

        // Layer 2: Radial light refraction (top-center highlight like light hitting glass)
        refractionPaint.shader = RadialGradient(
            w * 0.5f, h * 0.1f, w * 0.6f,
            intArrayOf(
                Color.argb(20, 255, 255, 255),
                Color.argb(5, 255, 255, 255),
                Color.argb(0, 0, 0, 0),
            ),
            floatArrayOf(0f, 0.5f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h * 0.5f, refractionPaint)

        // Layer 3: Inner edge highlight (top border glow)
        edgePaint.shader = LinearGradient(
            0f, 0f, w, 0f,
            intArrayOf(
                Color.argb(0, 255, 255, 255),
                Color.argb(30, 255, 255, 255),
                Color.argb(30, 255, 255, 255),
                Color.argb(0, 255, 255, 255),
            ),
            floatArrayOf(0f, 0.2f, 0.8f, 1f),
            Shader.TileMode.CLAMP
        )
        canvas.drawLine(0f, 0.5f, w, 0.5f, edgePaint)
    }
}

class ExpandableTabBarNativeView(
    private val context: Context,
    viewId: Int,
    params: Map<String, Any>,
    messenger: BinaryMessenger
) : PlatformView {

    private val rootView: FrameLayout
    private val channel: MethodChannel

    private val bottomRow: LinearLayout

    private val pillContainer: FrameLayout
    private val pillBgDrawable: GradientDrawable
    private val tabsLayout: LinearLayout
    private val gridContainer: FrameLayout

    private var toggleButton: FrameLayout? = null
    private var toggleIconView: FontIconView? = null

    private var tabs: List<TabItemData> = emptyList()
    private var gridItems: List<GridItemData> = emptyList()
    private var selectedIndex: Int = 0
    private var style: BarStyle = BarStyle()
    private var isExpanded: Boolean = false

    private val barHeightPx: Int
    private val toggleSizePx: Int
    private val gridItemSizePx: Int

    private var tabButtons: MutableList<FrameLayout> = mutableListOf()
    private var slidingHighlight: View? = null

    // Cached font typeface
    private var iconTypeface: Typeface? = null

    init {
        channel = MethodChannel(messenger, "expandable_tab_bar_view_$viewId")
        channel.setMethodCallHandler { call, result ->
            if (call.method == "updateConfig") {
                @Suppress("UNCHECKED_CAST")
                val newParams = call.arguments as? Map<String, Any> ?: emptyMap()
                val newIndex = (newParams["selectedIndex"] as? Int) ?: 0
                // Fast path: only index changed — just update selection, skip full rebuild
                if (newIndex != selectedIndex && tabButtons.isNotEmpty()) {
                    selectedIndex = newIndex
                    updateTabSelection()
                } else if (newIndex == selectedIndex && tabButtons.isNotEmpty()) {
                    // Nothing changed, skip rebuild
                } else {
                    parseConfig(newParams)
                    rebuildUI()
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        barHeightPx = dpToPx(60)
        toggleSizePx = dpToPx(60)
        gridItemSizePx = dpToPx(56)

        rootView = FrameLayout(context)
        rootView.setBackgroundColor(Color.TRANSPARENT)

        bottomRow = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.BOTTOM
        }

        pillContainer = FrameLayout(context)
        pillBgDrawable = GradientDrawable()
        pillContainer.background = pillBgDrawable
        pillContainer.clipToOutline = true
        pillContainer.clipChildren = true

        tabsLayout = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        gridContainer = FrameLayout(context).apply {
            alpha = 0f
        }

        // tabsLayout on top of gridContainer so tabs receive clicks
        pillContainer.addView(gridContainer, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ))
        pillContainer.addView(tabsLayout, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT, barHeightPx
        ))

        val bottomRowParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT
        ).apply {
            gravity = Gravity.BOTTOM
            marginStart = dpToPx(12)
            marginEnd = dpToPx(12)
            bottomMargin = dpToPx(24)
        }
        rootView.addView(bottomRow, bottomRowParams)

        parseConfig(params)
        rebuildUI()
    }

    override fun getView(): View = rootView
    override fun dispose() {}

    private fun loadIconFont(fontFamily: String?, fontPackage: String?): Typeface? {
        if (iconTypeface != null) return iconTypeface
        if (fontFamily == null) return null
        try {
            // Flutter bundles font assets. CupertinoIcons is at:
            // packages/cupertino_icons/CupertinoIcons.ttf
            val assetPath = if (fontPackage != null) {
                "fonts/packages/$fontPackage/$fontFamily.ttf"
            } else {
                "fonts/$fontFamily.ttf"
            }
            iconTypeface = Typeface.createFromAsset(context.assets, assetPath)
        } catch (e: Exception) {
            // Fallback: try Flutter's key-based asset path
            try {
                val altPath = if (fontPackage != null) {
                    "packages/$fontPackage/fonts/$fontFamily.ttf"
                } else {
                    "fonts/$fontFamily.ttf"
                }
                iconTypeface = Typeface.createFromAsset(context.assets, altPath)
            } catch (e2: Exception) {
                // Try common paths
                try {
                    iconTypeface = Typeface.createFromAsset(
                        context.assets,
                        "flutter_assets/packages/cupertino_icons/assets/CupertinoIcons.ttf"
                    )
                } catch (e3: Exception) {
                    iconTypeface = null
                }
            }
        }
        return iconTypeface
    }

    private fun parseConfig(params: Map<String, Any>) {
        @Suppress("UNCHECKED_CAST")
        val tabList = params["tabs"] as? List<Map<String, Any>> ?: emptyList()
        tabs = tabList.map {
            TabItemData(
                codePoint = it["codePoint"] as? Int,
                activeCodePoint = it["activeCodePoint"] as? Int,
                fontFamily = it["fontFamily"] as? String,
                fontPackage = it["fontPackage"] as? String,
                label = it["label"] as? String
            )
        }

        @Suppress("UNCHECKED_CAST")
        val gridList = params["gridItems"] as? List<Map<String, Any>> ?: emptyList()
        gridItems = gridList.map {
            GridItemData(
                codePoint = it["codePoint"] as? Int,
                fontFamily = it["fontFamily"] as? String,
                fontPackage = it["fontPackage"] as? String,
                label = it["label"] as? String ?: ""
            )
        }

        selectedIndex = (params["selectedIndex"] as? Int) ?: 0

        @Suppress("UNCHECKED_CAST")
        val s = params["style"] as? Map<String, Any> ?: emptyMap()
        style = BarStyle(
            backgroundColor = (s["backgroundColor"] as? Int) ?: style.backgroundColor,
            activeTabBgColor = (s["activeTabBackgroundColor"] as? Int) ?: style.activeTabBgColor,
            inactiveIconColor = (s["inactiveIconColor"] as? Int) ?: style.inactiveIconColor,
            activeIconColor = (s["activeIconColor"] as? Int) ?: style.activeIconColor,
            toggleIconColor = (s["toggleButtonIconColor"] as? Int) ?: style.toggleIconColor,
            toggleBgColor = (s["toggleButtonBackgroundColor"] as? Int) ?: style.toggleBgColor,
            gridIconBgColor = (s["gridIconBackgroundColor"] as? Int) ?: style.gridIconBgColor,
            gridLabelColor = (s["gridLabelColor"] as? Int) ?: style.gridLabelColor,
            gridIconColor = (s["gridIconColor"] as? Int) ?: style.gridIconColor,
            enableGlossy = (s["enableGlossyEffect"] as? Boolean) ?: style.enableGlossy,
            collapsedRadius = ((s["collapsedCornerRadius"] as? Double) ?: style.collapsedRadius.toDouble()).toFloat(),
            expandedRadius = ((s["expandedCornerRadius"] as? Double) ?: style.expandedRadius.toDouble()).toFloat(),
            gridItemRadius = ((s["gridItemCornerRadius"] as? Double) ?: style.gridItemRadius.toDouble()).toFloat(),
            gridColumns = (s["gridColumns"] as? Int) ?: style.gridColumns,
            animationDurationMs = ((s["animationDurationMs"] as? Int) ?: style.animationDurationMs.toInt()).toLong(),
            togglePosition = (s["togglePosition"] as? String) ?: style.togglePosition,
            enableHaptic = (s["enableHapticFeedback"] as? Boolean) ?: style.enableHaptic
        )

        // Pre-load icon font
        if (tabs.isNotEmpty()) {
            loadIconFont(tabs[0].fontFamily, tabs[0].fontPackage)
        }
    }

    private fun rebuildUI() {
        bottomRow.removeAllViews()
        tabsLayout.removeAllViews()
        gridContainer.removeAllViews()
        tabButtons.clear()
        toggleButton = null
        toggleIconView = null

        val showToggle = style.togglePosition != "none" && gridItems.isNotEmpty()
        val isLeft = style.togglePosition == "left"

        // Pill background — Apple Liquid Glass simulation
        pillBgDrawable.cornerRadius = dpToPxF(style.collapsedRadius)
        if (style.enableGlossy) {
            // Semi-transparent glass base
            pillBgDrawable.setColor(Color.argb(
                (Color.alpha(style.backgroundColor) * 0.4f).toInt().coerceAtLeast(40),
                Color.red(style.backgroundColor),
                Color.green(style.backgroundColor),
                Color.blue(style.backgroundColor)
            ))
            pillBgDrawable.setStroke(dpToPx(1), Color.argb(50, 255, 255, 255))

            // Multi-layer specular + refraction overlay (simulates Apple Liquid Glass)
            val specular = LiquidGlassOverlay(context)
            specular.layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
            pillContainer.addView(specular, 0)
        } else {
            pillBgDrawable.setColor(style.backgroundColor)
            pillBgDrawable.setStroke(1, Color.argb(25, 255, 255, 255))
        }

        tabsLayout.setPadding(dpToPx(8), 0, dpToPx(8), 0)

        // Build bottom row
        if (showToggle && isLeft) {
            toggleButton = makeToggleCircle()
            bottomRow.addView(toggleButton)
            addSpacer()
        }

        pillContainer.layoutParams = LinearLayout.LayoutParams(0, barHeightPx, 1f)
        bottomRow.addView(pillContainer)

        if (showToggle && !isLeft) {
            addSpacer()
            toggleButton = makeToggleCircle()
            bottomRow.addView(toggleButton)
        }

        // Sliding highlight — wide horizontal pill with liquid glass
        val highlightHeight = barHeightPx - dpToPx(6)
        val highlightWidth = barHeightPx + dpToPx(10)
        val highlight = FrameLayout(context).apply {
            val bg = GradientDrawable()
            bg.cornerRadius = highlightHeight / 2f
            if (style.enableGlossy) {
                bg.setColor(Color.argb(
                    (Color.alpha(style.activeTabBgColor) * 0.5f).toInt().coerceAtLeast(60),
                    Color.red(style.activeTabBgColor),
                    Color.green(style.activeTabBgColor),
                    Color.blue(style.activeTabBgColor)
                ))
                bg.setStroke(1, Color.argb(25, 255, 255, 255))
            } else {
                bg.setColor(style.activeTabBgColor)
            }
            background = bg
            clipToOutline = true
        }
        if (style.enableGlossy) {
            val spec = LiquidGlassOverlay(context)
            spec.layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
            highlight.addView(spec)
        }
        highlight.layoutParams = FrameLayout.LayoutParams(highlightWidth, highlightHeight).apply {
            gravity = Gravity.CENTER_VERTICAL
        }
        // Insert highlight between gridContainer and tabsLayout
        // pillContainer children order: gridContainer, [glossy], highlight, tabsLayout
        val highlightIndex = pillContainer.indexOfChild(tabsLayout)
        pillContainer.addView(highlight, highlightIndex)
        slidingHighlight = highlight

        // Tab buttons
        for ((index, tab) in tabs.withIndex()) {
            val btn = makeTabButton(tab, index)
            tabsLayout.addView(btn)
            tabButtons.add(btn)
        }

        // Position highlight right before first draw — all measurements are final
        rootView.viewTreeObserver.addOnPreDrawListener(object : android.view.ViewTreeObserver.OnPreDrawListener {
            override fun onPreDraw(): Boolean {
                rootView.viewTreeObserver.removeOnPreDrawListener(this)
                positionHighlight(animated = false)
                return true
            }
        })

        // Grid content
        buildGridContent()

        // Initial state
        tabsLayout.alpha = 1f
        gridContainer.alpha = 0f
        isExpanded = false
    }

    private fun addSpacer() {
        val spacer = View(context)
        spacer.layoutParams = LinearLayout.LayoutParams(dpToPx(8), 1)
        bottomRow.addView(spacer)
    }

    private fun makeFontIconView(codePoint: Int?, color: Int, sizeDp: Float): FontIconView {
        return FontIconView(context).apply {
            this.codePoint = codePoint ?: 0
            this.iconColor = color
            this.iconSizeDp = sizeDp
            this.typeface = iconTypeface
        }
    }

    private fun makeTabButton(tab: TabItemData, index: Int): FrameLayout {
        val size = barHeightPx - dpToPx(12)
        val container = FrameLayout(context)
        container.layoutParams = LinearLayout.LayoutParams(0, size, 1f).apply {
            gravity = Gravity.CENTER_VERTICAL
        }

        val isSelected = index == selectedIndex
        val cp = if (isSelected) (tab.activeCodePoint ?: tab.codePoint) else tab.codePoint
        val iconView = makeFontIconView(
            cp,
            if (isSelected) style.activeIconColor else style.inactiveIconColor,
            22f
        )
        iconView.layoutParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ).apply { gravity = Gravity.CENTER }

        container.addView(iconView)
        container.setOnClickListener {
            if (style.enableHaptic) {
                it.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
            }
            selectedIndex = index
            updateTabSelection()
            channel.invokeMethod("onTabSelected", index)
        }
        container.contentDescription = tab.label

        return container
    }

    private fun makeToggleCircle(): FrameLayout {
        val container = FrameLayout(context)
        container.layoutParams = LinearLayout.LayoutParams(
            toggleSizePx, toggleSizePx
        ).apply {
            gravity = Gravity.BOTTOM
        }

        val bg = GradientDrawable()
        bg.shape = GradientDrawable.OVAL
        if (style.enableGlossy) {
            bg.setColor(Color.argb(
                (Color.alpha(style.toggleBgColor) * 0.5f).toInt(),
                Color.red(style.toggleBgColor),
                Color.green(style.toggleBgColor),
                Color.blue(style.toggleBgColor)
            ))
            bg.setStroke(dpToPx(1), Color.argb(46, 255, 255, 255))
        } else {
            bg.setColor(style.toggleBgColor)
            bg.setStroke(1, Color.argb(25, 255, 255, 255))
        }
        container.background = makeRipple(bg)
        container.clipToOutline = true

        // Specular overlay for toggle
        if (style.enableGlossy) {
            val spec = LiquidGlassOverlay(context)
            spec.layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
            container.addView(spec)
        }
        container.isClickable = true

        // "+" icon
        val iconView = FontIconView(context).apply {
            codePoint = '+'.code
            iconColor = style.toggleIconColor
            iconSizeDp = 26f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.NORMAL)
        }
        iconView.layoutParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ).apply { gravity = Gravity.CENTER }
        container.addView(iconView)
        toggleIconView = iconView

        container.setOnClickListener {
            if (style.enableHaptic) {
                it.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
            }
            isExpanded = !isExpanded
            animateToggle()
            channel.invokeMethod("onToggle", isExpanded)
        }

        return container
    }

    private fun buildGridContent() {
        val gridLayout = GridLayout(context).apply {
            columnCount = style.gridColumns
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                topMargin = dpToPx(16)
                marginStart = dpToPx(8)
                marginEnd = dpToPx(8)
                bottomMargin = dpToPx(16)
            }
        }

        for ((index, item) in gridItems.withIndex()) {
            val cell = makeGridCell(item, index)
            val cellLp = GridLayout.LayoutParams().apply {
                width = 0
                columnSpec = GridLayout.spec(index % style.gridColumns, 1f)
                rowSpec = GridLayout.spec(index / style.gridColumns)
                setMargins(dpToPx(4), dpToPx(4), dpToPx(4), dpToPx(4))
            }
            gridLayout.addView(cell, cellLp)
        }

        gridContainer.addView(gridLayout)
    }

    private fun makeGridCell(item: GridItemData, index: Int): LinearLayout {
        val cell = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
        }

        // Flat background — glows on tap via ripple
        val gridBg = GradientDrawable()
        gridBg.cornerRadius = dpToPxF(style.gridItemRadius)
        gridBg.setColor(style.gridIconBgColor)

        val iconContainer = FrameLayout(context).apply {
            background = makeRipple(gridBg)
            isClickable = true
            isFocusable = true
            clipToOutline = true
            layoutParams = LinearLayout.LayoutParams(gridItemSizePx, gridItemSizePx).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }

        val iconView = makeFontIconView(item.codePoint, style.gridIconColor, 22f)
        iconView.layoutParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT
        ).apply { gravity = Gravity.CENTER }
        iconView.isClickable = false
        iconContainer.addView(iconView)

        val label = TextView(context).apply {
            text = item.label
            setTextColor(style.gridLabelColor)
            textSize = 11f
            gravity = Gravity.CENTER
            typeface = Typeface.DEFAULT
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dpToPx(6) }
        }

        cell.addView(iconContainer)
        cell.addView(label)

        // Click on iconContainer (has ripple), not cell
        iconContainer.setOnClickListener {
            if (style.enableHaptic) {
                it.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
            }
            channel.invokeMethod("onGridItemTapped", index)
        }

        return cell
    }

    private fun computeExpandedHeight(): Int {
        val totalRows = (gridItems.size + style.gridColumns - 1) / style.gridColumns
        val cellH = gridItemSizePx + dpToPx(6) + dpToPx(18) + dpToPx(8)
        return dpToPx(16) + totalRows * cellH + dpToPx(16)
    }

    private fun animateToggle() {
        val expandedH = computeExpandedHeight()
        val targetPillH = if (isExpanded) expandedH else barHeightPx
        val targetRadius = if (isExpanded) dpToPxF(style.expandedRadius) else dpToPxF(style.collapsedRadius)

        val currentH = (pillContainer.layoutParams as LinearLayout.LayoutParams).height
        val heightAnim = ValueAnimator.ofInt(currentH, targetPillH).apply {
            addUpdateListener {
                val lp = pillContainer.layoutParams as LinearLayout.LayoutParams
                lp.height = it.animatedValue as Int
                pillContainer.layoutParams = lp
            }
        }

        val radiusAnim = ValueAnimator.ofFloat(pillBgDrawable.cornerRadius, targetRadius).apply {
            addUpdateListener {
                pillBgDrawable.cornerRadius = it.animatedValue as Float
            }
        }

        val tabsAlphaTarget = if (isExpanded) 0f else 1f
        val gridAlphaTarget = if (isExpanded) 1f else 0f
        val highlightAlphaTarget = if (isExpanded) 0f else 1f
        val tabsAlpha = ValueAnimator.ofFloat(tabsLayout.alpha, tabsAlphaTarget).apply {
            addUpdateListener { tabsLayout.alpha = it.animatedValue as Float }
        }
        val gridAlpha = ValueAnimator.ofFloat(gridContainer.alpha, gridAlphaTarget).apply {
            addUpdateListener { gridContainer.alpha = it.animatedValue as Float }
        }
        // Hide/show the sliding highlight with the tabs
        val highlightAlpha = ValueAnimator.ofFloat(slidingHighlight?.alpha ?: 1f, highlightAlphaTarget).apply {
            addUpdateListener { slidingHighlight?.alpha = it.animatedValue as Float }
        }

        // Rotate + by 45° to become ×
        val targetRotation = if (isExpanded) 45f else 0f
        val rotationAnim = ValueAnimator.ofFloat(
            toggleButton?.rotation ?: 0f, targetRotation
        ).apply {
            addUpdateListener { toggleButton?.rotation = it.animatedValue as Float }
        }

        // Bouncy spring animation for expand/collapse
        AnimatorSet().apply {
            playTogether(heightAnim, radiusAnim, tabsAlpha, gridAlpha, highlightAlpha, rotationAnim)
            duration = style.animationDurationMs + 150
            interpolator = android.view.animation.OvershootInterpolator(1.2f)
            start()
        }
    }

    private fun updateTabSelection() {
        for ((index, btn) in tabButtons.withIndex()) {
            val isSelected = index == selectedIndex
            val iconView = btn.getChildAt(0) as? FontIconView ?: continue
            val tab = tabs[index]
            iconView.codePoint = (if (isSelected) (tab.activeCodePoint ?: tab.codePoint) else tab.codePoint) ?: 0
            iconView.iconColor = if (isSelected) style.activeIconColor else style.inactiveIconColor
            iconView.invalidate()
        }
        // Slide highlight
        positionHighlight(animated = true)
    }

    private fun positionHighlight(animated: Boolean) {
        val highlight = slidingHighlight ?: return
        if (selectedIndex >= tabButtons.size) return
        val selectedBtn = tabButtons[selectedIndex]

        // Map button center to pillContainer coordinates
        val loc = IntArray(2)
        selectedBtn.getLocationInWindow(loc)
        val btnCenterInWindow = loc[0] + selectedBtn.width / 2

        pillContainer.getLocationInWindow(loc)
        val pillLeftInWindow = loc[0]

        val highlightW = highlight.layoutParams.width
        val targetX = (btnCenterInWindow - pillLeftInWindow - highlightW / 2).toFloat()

        if (animated) {
            highlight.animate()
                .x(targetX)
                .setDuration(300)
                .setInterpolator(android.view.animation.OvershootInterpolator(0.8f))
                .start()
        } else {
            highlight.x = targetX
        }
    }

    private fun dpToPx(dp: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, dp.toFloat(), context.resources.displayMetrics).toInt()

    private fun dpToPxF(dp: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, dp, context.resources.displayMetrics)

    /** Creates a RippleDrawable with a white ripple over the given background. */
    private fun makeRipple(bgDrawable: GradientDrawable): RippleDrawable {
        val rippleColor = ColorStateList.valueOf(Color.argb(40, 255, 255, 255))
        val mask = GradientDrawable()
        mask.shape = bgDrawable.shape
        mask.cornerRadius = bgDrawable.cornerRadius
        mask.setColor(Color.WHITE)
        return RippleDrawable(rippleColor, bgDrawable, mask)
    }

}
