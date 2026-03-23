import Flutter
import UIKit

// MARK: - Data Models

struct NativeTabItem {
  let icon: String
  let activeIcon: String?
  let label: String?
}

struct NativeGridItem {
  let icon: String
  let label: String
}

struct NativeStyle {
  var backgroundColor: UIColor = UIColor(hex: 0xCC1C1C1E)
  var activeTabBgColor: UIColor = UIColor(hex: 0xFF3A3A3C)
  var inactiveIconColor: UIColor = UIColor(hex: 0xFF8E8E93)
  var activeIconColor: UIColor = .white
  var toggleIconColor: UIColor = .white
  var toggleBgColor: UIColor = UIColor(hex: 0xFF3A3A3C)
  var gridIconBgColor: UIColor = UIColor(hex: 0xFF2C2C2E)
  var gridLabelColor: UIColor = UIColor(hex: 0xFF8E8E93)
  var gridIconColor: UIColor = .white
  var enableGlossy: Bool = true
  var collapsedRadius: CGFloat = 30.0
  var expandedRadius: CGFloat = 22.0
  var gridItemRadius: CGFloat = 16.0
  var gridColumns: Int = 4
  var animationDuration: TimeInterval = 0.35
  var togglePosition: String = "right"
  var enableHaptic: Bool = true
}

// MARK: - Platform View

class ExpandableTabBarPlatformView: NSObject, FlutterPlatformView {
  private let containerView: UIView
  private let channel: FlutterMethodChannel
  private var tabBarView: ExpandableTabBarNativeView!

  init(frame: CGRect, viewId: Int64, args: [String: Any], messenger: FlutterBinaryMessenger) {
    containerView = UIView(frame: frame)
    containerView.backgroundColor = .clear
    channel = FlutterMethodChannel(
      name: "expandable_tab_bar_view_\(viewId)",
      binaryMessenger: messenger
    )

    super.init()

    let config = Self.parseConfig(args)
    tabBarView = ExpandableTabBarNativeView(
      tabs: config.tabs,
      gridItems: config.gridItems,
      selectedIndex: config.selectedIndex,
      style: config.style,
      channel: channel
    )
    tabBarView.translatesAutoresizingMaskIntoConstraints = false
    containerView.addSubview(tabBarView)
    NSLayoutConstraint.activate([
      tabBarView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
      tabBarView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
      tabBarView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
      tabBarView.topAnchor.constraint(equalTo: containerView.topAnchor),
    ])

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(nil); return }
      switch call.method {
      case "setSelectedIndex":
        if let args = call.arguments as? [String: Any],
           let idx = args["index"] as? Int {
          if idx != self.tabBarView.currentSelectedIndex {
            self.tabBarView.updateSelectedIndex(idx)
          }
        }
        result(nil)
      case "setStyle":
        if let styleArgs = call.arguments as? [String: Any] {
          self.tabBarView.updateStyle(styleArgs)
        }
        result(nil)
      case "setItems":
        if let args = call.arguments as? [String: Any] {
          let tabs = (args["tabs"] as? [[String: Any]])?.map {
            NativeTabItem(
              icon: $0["icon"] as? String ?? "circle",
              activeIcon: $0["activeIcon"] as? String,
              label: $0["label"] as? String
            )
          } ?? []
          let gridItems = (args["gridItems"] as? [[String: Any]])?.map {
            NativeGridItem(
              icon: $0["icon"] as? String ?? "circle",
              label: $0["label"] as? String ?? ""
            )
          } ?? []
          let selectedIndex = args["selectedIndex"] as? Int ?? 0
          self.tabBarView.updateItems(tabs: tabs, gridItems: gridItems, selectedIndex: selectedIndex)
        }
        result(nil)
      case "updateConfig":
        // Legacy: full config update — only handle selectedIndex for backwards compat
        if let args = call.arguments as? [String: Any] {
          let newIndex = args["selectedIndex"] as? Int ?? 0
          if newIndex != self.tabBarView.currentSelectedIndex {
            self.tabBarView.updateSelectedIndex(newIndex)
          }
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { containerView }

  private static func parseConfig(_ args: [String: Any]) -> (
    tabs: [NativeTabItem], gridItems: [NativeGridItem], selectedIndex: Int, style: NativeStyle
  ) {
    var tabs: [NativeTabItem] = []
    if let tabList = args["tabs"] as? [[String: Any]] {
      tabs = tabList.map {
        NativeTabItem(
          icon: $0["icon"] as? String ?? "circle",
          activeIcon: $0["activeIcon"] as? String,
          label: $0["label"] as? String
        )
      }
    }

    var gridItems: [NativeGridItem] = []
    if let gridList = args["gridItems"] as? [[String: Any]] {
      gridItems = gridList.map {
        NativeGridItem(
          icon: $0["icon"] as? String ?? "circle",
          label: $0["label"] as? String ?? ""
        )
      }
    }

    let selectedIndex = args["selectedIndex"] as? Int ?? 0

    var style = NativeStyle()
    if let s = args["style"] as? [String: Any] {
      if let v = s["backgroundColor"] as? Int { style.backgroundColor = UIColor(hex: v) }
      if let v = s["activeTabBackgroundColor"] as? Int { style.activeTabBgColor = UIColor(hex: v) }
      if let v = s["inactiveIconColor"] as? Int { style.inactiveIconColor = UIColor(hex: v) }
      if let v = s["activeIconColor"] as? Int { style.activeIconColor = UIColor(hex: v) }
      if let v = s["toggleButtonIconColor"] as? Int { style.toggleIconColor = UIColor(hex: v) }
      if let v = s["toggleButtonBackgroundColor"] as? Int { style.toggleBgColor = UIColor(hex: v) }
      if let v = s["gridIconBackgroundColor"] as? Int { style.gridIconBgColor = UIColor(hex: v) }
      if let v = s["gridLabelColor"] as? Int { style.gridLabelColor = UIColor(hex: v) }
      if let v = s["gridIconColor"] as? Int { style.gridIconColor = UIColor(hex: v) }
      if let v = s["enableGlossyEffect"] as? Bool { style.enableGlossy = v }
      if let v = s["collapsedCornerRadius"] as? Double { style.collapsedRadius = CGFloat(v) }
      if let v = s["expandedCornerRadius"] as? Double { style.expandedRadius = CGFloat(v) }
      if let v = s["gridItemCornerRadius"] as? Double { style.gridItemRadius = CGFloat(v) }
      if let v = s["gridColumns"] as? Int { style.gridColumns = v }
      if let v = s["animationDurationMs"] as? Int { style.animationDuration = Double(v) / 1000.0 }
      if let v = s["togglePosition"] as? String { style.togglePosition = v }
      if let v = s["enableHapticFeedback"] as? Bool { style.enableHaptic = v }
    }

    return (tabs, gridItems, selectedIndex, style)
  }
}

// MARK: - Native Tab Bar View

class ExpandableTabBarNativeView: UIView {
  private var tabs: [NativeTabItem]
  private var gridItems: [NativeGridItem]
  private(set) var currentSelectedIndex: Int
  private var style: NativeStyle
  private let channel: FlutterMethodChannel

  private var isExpanded = false

  // Pill bar (holds tabs when collapsed, grid when expanded)
  private let pillContainer = UIView()
  // Shadow host wraps pill — clipsToBounds on pill kills shadows, so we use a separate layer
  private let pillShadowHost = UIView()
  // Toggle circle (separate from pill) — UIView instead of UIButton for glass compatibility
  private let toggleCircle = UIView()
  private let toggleShadowHost = UIView()
  private var toggleIconView: UIImageView?

  // Pill internals
  private var blurView: UIVisualEffectView?
  private let tabsRow = UIView()
  private let gridOverlay = UIView()
  private var tabButtons: [UIButton] = []
  private let slidingHighlight = UIView() // sliding pill behind selected tab

  // Constants
  private let barHeight: CGFloat = 60
  private let sideMargin: CGFloat = 12
  private let toggleSize: CGFloat = 60
  private let gap: CGFloat = 10
  private let tabIconSize: CGFloat = 24
  private let gridItemSize: CGFloat = 56
  private let gridIconSize: CGFloat = 24

  private var pillHeightConstraint: NSLayoutConstraint!
  private var expandedHeight: CGFloat = 0

  init(
    tabs: [NativeTabItem],
    gridItems: [NativeGridItem],
    selectedIndex: Int,
    style: NativeStyle,
    channel: FlutterMethodChannel
  ) {
    self.tabs = tabs
    self.gridItems = gridItems
    self.currentSelectedIndex = selectedIndex
    self.style = style
    self.channel = channel
    super.init(frame: .zero)
    buildUI()
  }

  required init?(coder: NSCoder) { fatalError() }

  func updateSelectedIndex(_ index: Int) {
    currentSelectedIndex = index
    updateTabSelection()
  }

  /// Update style properties at runtime (colors, glossy, etc.)
  func updateStyle(_ styleArgs: [String: Any]) {
    if let v = styleArgs["activeIconColor"] as? Int {
      style.activeIconColor = UIColor(hex: v)
    }
    if let v = styleArgs["inactiveIconColor"] as? Int {
      style.inactiveIconColor = UIColor(hex: v)
    }
    if let v = styleArgs["toggleButtonIconColor"] as? Int {
      style.toggleIconColor = UIColor(hex: v)
      toggleIconView?.tintColor = style.toggleIconColor
    }
    // Re-apply icon tints for active/inactive
    updateTabSelection()
  }

  /// Replace tabs and grid items at runtime
  func updateItems(tabs newTabs: [NativeTabItem], gridItems newGridItems: [NativeGridItem], selectedIndex: Int) {
    self.tabs = newTabs
    self.gridItems = newGridItems
    self.currentSelectedIndex = selectedIndex

    // Rebuild tab buttons
    for btn in tabButtons { btn.removeFromSuperview() }
    tabButtons.removeAll()
    if let stack = tabsRow.subviews.compactMap({ $0 as? UIStackView }).first {
      stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
      for (index, tab) in newTabs.enumerated() {
        let btn = makeTabButton(tab: tab, index: index)
        stack.addArrangedSubview(btn)
        tabButtons.append(btn)
      }
    }

    // Rebuild grid
    gridOverlay.subviews.forEach { $0.removeFromSuperview() }
    computeExpandedHeight()
    buildGridContent()

    // Update highlight position
    hasLaidOutOnce = false
    setNeedsLayout()
  }

  // MARK: - Build UI

  private func buildUI() {
    backgroundColor = .clear
    computeExpandedHeight()

    let showToggle = style.togglePosition != "none" && !gridItems.isEmpty
    let isLeft = style.togglePosition == "left"

    // --- Shadow host (does NOT clip, holds the shadow) ---
    pillShadowHost.translatesAutoresizingMaskIntoConstraints = false
    pillShadowHost.backgroundColor = .clear
    pillShadowHost.clipsToBounds = false
    addSubview(pillShadowHost)

    // --- Pill (clips content, sits inside shadow host) ---
    pillContainer.translatesAutoresizingMaskIntoConstraints = false
    pillContainer.clipsToBounds = true
    pillContainer.layer.cornerRadius = style.collapsedRadius
    pillContainer.layer.cornerCurve = .continuous
    pillShadowHost.addSubview(pillContainer)

    // Pin pill to shadow host edges
    NSLayoutConstraint.activate([
      pillContainer.leadingAnchor.constraint(equalTo: pillShadowHost.leadingAnchor),
      pillContainer.trailingAnchor.constraint(equalTo: pillShadowHost.trailingAnchor),
      pillContainer.topAnchor.constraint(equalTo: pillShadowHost.topAnchor),
      pillContainer.bottomAnchor.constraint(equalTo: pillShadowHost.bottomAnchor),
    ])

    pillHeightConstraint = pillShadowHost.heightAnchor.constraint(equalToConstant: barHeight)

    var constraints: [NSLayoutConstraint] = [
      pillHeightConstraint,
      pillShadowHost.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
    ]

    if showToggle && isLeft {
      constraints.append(pillShadowHost.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin + toggleSize + gap))
      constraints.append(pillShadowHost.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
    } else if showToggle {
      constraints.append(pillShadowHost.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
      constraints.append(pillShadowHost.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -(sideMargin + toggleSize + gap)))
    } else {
      constraints.append(pillShadowHost.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
      constraints.append(pillShadowHost.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
    }
    NSLayoutConstraint.activate(constraints)

    // Apply shadow to shadow host
    applyShadow(to: pillShadowHost, radius: style.collapsedRadius)

    // Pill background
    setupPillBackground()

    // Tabs row (visible when collapsed)
    buildTabsRow()

    // Grid overlay (visible when expanded)
    buildGridOverlay()

    // --- Toggle circle ---
    if showToggle {
      buildToggleCircle(isLeft: isLeft)
    }
  }

  /// Configurable drop shadow matching native UITabBar depth
  private func applyShadow(to view: UIView, radius cornerRadius: CGFloat) {
    view.layer.shadowColor = UIColor.black.cgColor
    view.layer.shadowOpacity = 0.35
    view.layer.shadowOffset = CGSize(width: 0, height: 4)
    view.layer.shadowRadius = 16
    view.layer.shadowPath = UIBezierPath(roundedRect: view.bounds, cornerRadius: cornerRadius).cgPath
  }

  private func setupPillBackground() {
    if style.enableGlossy {
      addLiquidGlass(to: pillContainer, storeBlur: true)
    } else {
      pillContainer.backgroundColor = style.backgroundColor
    }
  }

  /// Adds native Apple Liquid Glass (iOS 26+) with polished fallback for older versions.
  /// The fallback layers: blur → tint → specular top highlight → border
  @discardableResult
  private func addLiquidGlass(to container: UIView, storeBlur: Bool = false) -> UIVisualEffectView? {
    if #available(iOS 26.0, *) {
      // Native Apple Liquid Glass via UIGlassEffect
      let glassEffect = UIGlassEffect()
      let effectView = UIVisualEffectView(effect: glassEffect)
      effectView.translatesAutoresizingMaskIntoConstraints = false
      container.addSubview(effectView)
      NSLayoutConstraint.activate([
        effectView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        effectView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        effectView.topAnchor.constraint(equalTo: container.topAnchor),
        effectView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
      ])
      if storeBlur { blurView = effectView }
      return effectView
    } else {
      // Fallback for iOS < 26: frosted blur + tint + specular highlight
      let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterialDark))
      blur.translatesAutoresizingMaskIntoConstraints = false
      container.addSubview(blur)
      pinEdges(blur, to: container)
      if storeBlur { blurView = blur }

      // Subtle color tint over the blur
      let tint = UIView()
      tint.backgroundColor = style.backgroundColor.withAlphaComponent(0.25)
      tint.translatesAutoresizingMaskIntoConstraints = false
      blur.contentView.addSubview(tint)
      pinEdges(tint, to: blur.contentView)

      // Specular top-edge highlight — mimics the bright reflection on real glass
      let specular = CAGradientLayer()
      specular.colors = [
        UIColor.white.withAlphaComponent(0.28).cgColor,
        UIColor.white.withAlphaComponent(0.0).cgColor,
      ]
      specular.startPoint = CGPoint(x: 0.5, y: 0)
      specular.endPoint = CGPoint(x: 0.5, y: 1)
      // Will be sized in layoutSubviews via tag lookup
      specular.frame = CGRect(x: 0, y: 0, width: container.bounds.width, height: 1)
      specular.name = "specularHighlight"
      container.layer.addSublayer(specular)

      // Glass border
      container.layer.borderWidth = 0.5
      container.layer.borderColor = UIColor.white.withAlphaComponent(0.2).cgColor

      return blur
    }
  }

  /// Adds a lighter glass effect for nested elements (highlight, toggle, grid items)
  @discardableResult
  private func addInnerGlass(to container: UIView) -> UIVisualEffectView? {
    if #available(iOS 26.0, *) {
      let glassEffect = UIGlassEffect()
      let effectView = UIVisualEffectView(effect: glassEffect)
      effectView.translatesAutoresizingMaskIntoConstraints = false
      effectView.isUserInteractionEnabled = false
      container.addSubview(effectView)
      pinEdges(effectView, to: container)
      return effectView
    } else {
      // Lighter blur for inner elements
      let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
      blur.translatesAutoresizingMaskIntoConstraints = false
      blur.isUserInteractionEnabled = false
      container.addSubview(blur)
      pinEdges(blur, to: container)

      container.layer.borderWidth = 0.5
      container.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor

      return blur
    }
  }

  /// Pins all edges of a subview to its parent
  private func pinEdges(_ child: UIView, to parent: UIView) {
    NSLayoutConstraint.activate([
      child.leadingAnchor.constraint(equalTo: parent.leadingAnchor),
      child.trailingAnchor.constraint(equalTo: parent.trailingAnchor),
      child.topAnchor.constraint(equalTo: parent.topAnchor),
      child.bottomAnchor.constraint(equalTo: parent.bottomAnchor),
    ])
  }

  // MARK: - Tabs Row

  private func buildTabsRow() {
    tabsRow.translatesAutoresizingMaskIntoConstraints = false
    pillContainer.addSubview(tabsRow)

    NSLayoutConstraint.activate([
      tabsRow.leadingAnchor.constraint(equalTo: pillContainer.leadingAnchor, constant: 8),
      tabsRow.trailingAnchor.constraint(equalTo: pillContainer.trailingAnchor, constant: -8),
      tabsRow.topAnchor.constraint(equalTo: pillContainer.topAnchor),
      tabsRow.heightAnchor.constraint(equalToConstant: barHeight),
    ])

    // Sliding highlight — wide horizontal pill with liquid glass
    let highlightHeight = barHeight - 6
    let highlightWidth = barHeight + 10
    slidingHighlight.layer.cornerRadius = highlightHeight / 2
    slidingHighlight.layer.cornerCurve = .continuous
    slidingHighlight.clipsToBounds = true
    slidingHighlight.translatesAutoresizingMaskIntoConstraints = false
    if style.enableGlossy {
      slidingHighlight.backgroundColor = .clear
      addInnerGlass(to: slidingHighlight)
    } else {
      slidingHighlight.backgroundColor = style.activeTabBgColor
    }
    tabsRow.addSubview(slidingHighlight)

    slidingHighlight.widthAnchor.constraint(equalToConstant: highlightWidth).isActive = true
    slidingHighlight.heightAnchor.constraint(equalToConstant: highlightHeight).isActive = true
    slidingHighlight.centerYAnchor.constraint(equalTo: tabsRow.centerYAnchor).isActive = true

    let stack = UIStackView()
    stack.axis = .horizontal
    stack.distribution = .fillEqually
    stack.alignment = .center
    stack.translatesAutoresizingMaskIntoConstraints = false
    tabsRow.addSubview(stack)

    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: tabsRow.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: tabsRow.trailingAnchor),
      stack.topAnchor.constraint(equalTo: tabsRow.topAnchor),
      stack.bottomAnchor.constraint(equalTo: tabsRow.bottomAnchor),
    ])

    for (index, tab) in tabs.enumerated() {
      let btn = makeTabButton(tab: tab, index: index)
      stack.addArrangedSubview(btn)
      tabButtons.append(btn)
    }
  }

  // MARK: - Grid Overlay

  private func buildGridOverlay() {
    gridOverlay.alpha = 0
    gridOverlay.translatesAutoresizingMaskIntoConstraints = false
    pillContainer.addSubview(gridOverlay)

    NSLayoutConstraint.activate([
      gridOverlay.leadingAnchor.constraint(equalTo: pillContainer.leadingAnchor, constant: 16),
      gridOverlay.trailingAnchor.constraint(equalTo: pillContainer.trailingAnchor, constant: -16),
      gridOverlay.topAnchor.constraint(equalTo: pillContainer.topAnchor, constant: 20),
      gridOverlay.bottomAnchor.constraint(lessThanOrEqualTo: pillContainer.bottomAnchor, constant: -16),
    ])

    buildGridContent()
  }

  /// Populates grid overlay with cells — called on init and when items update.
  private func buildGridContent() {
    let columns = style.gridColumns
    let spacing: CGFloat = 8
    let totalRows = (gridItems.count + columns - 1) / columns

    let verticalStack = UIStackView()
    verticalStack.axis = .vertical
    verticalStack.spacing = spacing
    verticalStack.translatesAutoresizingMaskIntoConstraints = false
    gridOverlay.addSubview(verticalStack)

    NSLayoutConstraint.activate([
      verticalStack.leadingAnchor.constraint(equalTo: gridOverlay.leadingAnchor),
      verticalStack.trailingAnchor.constraint(equalTo: gridOverlay.trailingAnchor),
      verticalStack.topAnchor.constraint(equalTo: gridOverlay.topAnchor),
      verticalStack.bottomAnchor.constraint(equalTo: gridOverlay.bottomAnchor),
    ])

    for row in 0..<totalRows {
      let rowStack = UIStackView()
      rowStack.axis = .horizontal
      rowStack.distribution = .fillEqually
      rowStack.spacing = spacing

      for col in 0..<columns {
        let idx = row * columns + col
        if idx < gridItems.count {
          let cell = makeGridCell(item: gridItems[idx], index: idx)
          rowStack.addArrangedSubview(cell)
        } else {
          let spacer = UIView()
          rowStack.addArrangedSubview(spacer)
        }
      }

      verticalStack.addArrangedSubview(rowStack)
      rowStack.heightAnchor.constraint(equalToConstant: gridItemSize + 6 + 18).isActive = true
    }
  }

  private func computeExpandedHeight() {
    let columns = style.gridColumns
    let totalRows = (gridItems.count + columns - 1) / columns
    let cellHeight: CGFloat = gridItemSize + 6 + 18
    let spacing: CGFloat = 8
    let gridHeight = CGFloat(totalRows) * cellHeight + CGFloat(totalRows - 1) * spacing
    expandedHeight = 20 + gridHeight + 20
  }

  // MARK: - Toggle Circle

  private func buildToggleCircle(isLeft: Bool) {
    toggleCircle.translatesAutoresizingMaskIntoConstraints = false
    toggleCircle.clipsToBounds = true
    toggleCircle.layer.cornerRadius = toggleSize / 2
    toggleCircle.layer.cornerCurve = .continuous
    toggleCircle.isUserInteractionEnabled = true

    // Glass background — use shadow host so toggle can clip AND cast shadow
    toggleShadowHost.translatesAutoresizingMaskIntoConstraints = false
    toggleShadowHost.backgroundColor = .clear
    toggleShadowHost.clipsToBounds = false

    if style.enableGlossy {
      toggleCircle.backgroundColor = .clear
      addInnerGlass(to: toggleCircle)
    } else {
      toggleCircle.backgroundColor = style.toggleBgColor
      toggleCircle.layer.borderWidth = 0.5
      toggleCircle.layer.borderColor = UIColor.white.withAlphaComponent(0.1).cgColor
    }

    // "+" icon as UIImageView (on top of glass)
    let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
    let iconIV = UIImageView(image: UIImage(systemName: "plus", withConfiguration: config))
    iconIV.tintColor = style.toggleIconColor
    iconIV.contentMode = .scaleAspectFit
    iconIV.translatesAutoresizingMaskIntoConstraints = false
    iconIV.isUserInteractionEnabled = false
    toggleCircle.addSubview(iconIV)
    toggleIconView = iconIV
    NSLayoutConstraint.activate([
      iconIV.centerXAnchor.constraint(equalTo: toggleCircle.centerXAnchor),
      iconIV.centerYAnchor.constraint(equalTo: toggleCircle.centerYAnchor),
      iconIV.widthAnchor.constraint(equalToConstant: 24),
      iconIV.heightAnchor.constraint(equalToConstant: 24),
    ])

    // Tap gesture
    let tap = UITapGestureRecognizer(target: self, action: #selector(toggleTapped))
    toggleCircle.addGestureRecognizer(tap)

    // Add toggle inside shadow host
    addSubview(toggleShadowHost)
    toggleShadowHost.addSubview(toggleCircle)
    toggleCircle.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      toggleCircle.leadingAnchor.constraint(equalTo: toggleShadowHost.leadingAnchor),
      toggleCircle.trailingAnchor.constraint(equalTo: toggleShadowHost.trailingAnchor),
      toggleCircle.topAnchor.constraint(equalTo: toggleShadowHost.topAnchor),
      toggleCircle.bottomAnchor.constraint(equalTo: toggleShadowHost.bottomAnchor),
    ])

    // Apply shadow to toggle
    applyShadow(to: toggleShadowHost, radius: toggleSize / 2)

    var tc: [NSLayoutConstraint] = [
      toggleShadowHost.widthAnchor.constraint(equalToConstant: toggleSize),
      toggleShadowHost.heightAnchor.constraint(equalToConstant: toggleSize),
      toggleShadowHost.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
    ]
    if isLeft {
      tc.append(toggleShadowHost.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
    } else {
      tc.append(toggleShadowHost.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
    }
    NSLayoutConstraint.activate(tc)
  }

  // MARK: - Factory

  private func makeTabButton(tab: NativeTabItem, index: Int) -> UIButton {
    let btn = UIButton(type: .system)
    let size = barHeight - 12

    let symConfig = UIImage.SymbolConfiguration(pointSize: tabIconSize, weight: .medium)
    let isSelected = index == currentSelectedIndex
    let iconName = (isSelected ? tab.activeIcon : nil) ?? tab.icon

    btn.setImage(UIImage(systemName: iconName, withConfiguration: symConfig), for: .normal)
    btn.tintColor = isSelected ? style.activeIconColor : style.inactiveIconColor
    btn.backgroundColor = .clear
    btn.layer.cornerRadius = size / 2
    btn.clipsToBounds = true
    btn.tag = index
    btn.addTarget(self, action: #selector(tabTapped(_:)), for: .touchUpInside)
    btn.accessibilityLabel = tab.label

    btn.widthAnchor.constraint(equalToConstant: size).isActive = true
    btn.heightAnchor.constraint(equalToConstant: size).isActive = true

    return btn
  }

  private func makeGridCell(item: NativeGridItem, index: Int) -> UIView {
    let cell = UIView()

    // Icon background — glass when enabled, flat otherwise
    let iconBg = UIView()
    iconBg.layer.cornerRadius = style.gridItemRadius
    iconBg.layer.cornerCurve = .continuous
    iconBg.clipsToBounds = true
    iconBg.translatesAutoresizingMaskIntoConstraints = false
    iconBg.tag = 100
    if style.enableGlossy {
      // Dark tinted background with glass-style border — no blur to avoid white flash on expand
      iconBg.backgroundColor = style.gridIconBgColor.withAlphaComponent(0.6)
      iconBg.layer.borderWidth = 0.5
      iconBg.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
    } else {
      iconBg.backgroundColor = style.gridIconBgColor
    }
    cell.addSubview(iconBg)

    // Icon image
    let symConfig = UIImage.SymbolConfiguration(pointSize: gridIconSize, weight: .medium)
    let iconView = UIImageView(image: UIImage(systemName: item.icon, withConfiguration: symConfig))
    iconView.tintColor = style.gridIconColor
    iconView.contentMode = .scaleAspectFit
    iconView.translatesAutoresizingMaskIntoConstraints = false
    iconBg.addSubview(iconView)

    // Label
    let label = UILabel()
    label.text = item.label
    label.font = .systemFont(ofSize: 11)
    label.textColor = style.gridLabelColor
    label.textAlignment = .center
    label.translatesAutoresizingMaskIntoConstraints = false
    cell.addSubview(label)

    NSLayoutConstraint.activate([
      iconBg.topAnchor.constraint(equalTo: cell.topAnchor),
      iconBg.centerXAnchor.constraint(equalTo: cell.centerXAnchor),
      iconBg.widthAnchor.constraint(equalToConstant: gridItemSize),
      iconBg.heightAnchor.constraint(equalToConstant: gridItemSize),
      iconView.centerXAnchor.constraint(equalTo: iconBg.centerXAnchor),
      iconView.centerYAnchor.constraint(equalTo: iconBg.centerYAnchor),
      label.topAnchor.constraint(equalTo: iconBg.bottomAnchor, constant: 6),
      label.centerXAnchor.constraint(equalTo: cell.centerXAnchor),
      label.widthAnchor.constraint(lessThanOrEqualTo: cell.widthAnchor),
    ])

    // Press highlight with touch down/up
    cell.tag = index
    cell.isUserInteractionEnabled = true
    let pressGesture = GridPressGestureRecognizer(target: self, action: #selector(gridItemPressed(_:)))
    pressGesture.gridIndex = index
    pressGesture.cancelsTouchesInView = false
    cell.addGestureRecognizer(pressGesture)

    let tap = UITapGestureRecognizer(target: self, action: #selector(gridItemTapped(_:)))
    cell.addGestureRecognizer(tap)

    return cell
  }

  // MARK: - Actions

  @objc private func tabTapped(_ sender: UIButton) {
    if style.enableHaptic {
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    addRipple(to: sender, at: CGPoint(x: sender.bounds.midX, y: sender.bounds.midY))
    currentSelectedIndex = sender.tag
    updateTabSelection()
    channel.invokeMethod("onTabSelected", arguments: sender.tag)
  }

  @objc private func toggleTapped() {
    if style.enableHaptic {
      UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    addRipple(to: toggleCircle, at: CGPoint(x: toggleCircle.bounds.midX, y: toggleCircle.bounds.midY))
    isExpanded.toggle()
    animateToggle()
    channel.invokeMethod("onToggle", arguments: isExpanded)
  }

  @objc private func gridItemTapped(_ gesture: UITapGestureRecognizer) {
    guard let v = gesture.view else { return }
    if style.enableHaptic {
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    if let iconBg = v.viewWithTag(100) {
      // Flash glow on tap — overlay then fade out
      let glowOverlay = UIView()
      glowOverlay.backgroundColor = UIColor.white.withAlphaComponent(0.25)
      glowOverlay.frame = iconBg.bounds
      glowOverlay.layer.cornerRadius = iconBg.layer.cornerRadius
      glowOverlay.clipsToBounds = true
      iconBg.addSubview(glowOverlay)
      UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseOut) {
        glowOverlay.alpha = 0
      } completion: { _ in
        glowOverlay.removeFromSuperview()
      }
    }
    channel.invokeMethod("onGridItemTapped", arguments: v.tag)
  }

  @objc private func gridItemPressed(_ gesture: GridPressGestureRecognizer) {
    guard let cell = gesture.view else { return }
    switch gesture.state {
    case .began:
      UIView.animate(withDuration: 0.1) {
        cell.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
      }
    case .ended, .cancelled, .failed:
      UIView.animate(withDuration: 0.2) {
        cell.transform = .identity
      }
    default:
      break
    }
  }

  // MARK: - Animations

  private func animateToggle() {
    let targetH = isExpanded ? expandedHeight : barHeight
    let targetR = isExpanded ? style.expandedRadius : style.collapsedRadius
    let angle: CGFloat = isExpanded ? .pi / 4 : 0

    // Bouncy spring animation for expand/collapse
    UIView.animate(
      withDuration: style.animationDuration + 0.15,
      delay: 0,
      usingSpringWithDamping: 0.65,
      initialSpringVelocity: 0.8,
      options: .curveEaseInOut
    ) {
      self.pillHeightConstraint.constant = targetH
      self.pillContainer.layer.cornerRadius = targetR
      self.pillShadowHost.layer.shadowPath = UIBezierPath(
        roundedRect: CGRect(x: 0, y: 0, width: self.pillShadowHost.bounds.width, height: targetH),
        cornerRadius: targetR
      ).cgPath
      self.tabsRow.alpha = self.isExpanded ? 0 : 1
      self.gridOverlay.alpha = self.isExpanded ? 1 : 0
      self.toggleShadowHost.transform = CGAffineTransform(rotationAngle: angle)
      self.superview?.layoutIfNeeded()
    }
  }

  private func updateTabSelection() {
    let symConfig = UIImage.SymbolConfiguration(pointSize: tabIconSize, weight: .medium)

    for (index, btn) in tabButtons.enumerated() {
      let isSelected = index == currentSelectedIndex
      let tab = tabs[index]
      let iconName = (isSelected ? tab.activeIcon : nil) ?? tab.icon
      let newImage = UIImage(systemName: iconName, withConfiguration: symConfig)
      let newTint = isSelected ? style.activeIconColor : style.inactiveIconColor

      // Cross-dissolve icon swap — matches native UITabBar transition
      UIView.transition(with: btn, duration: 0.25, options: .transitionCrossDissolve) {
        btn.setImage(newImage, for: .normal)
        btn.tintColor = newTint
      }

      // Subtle bounce on the newly selected tab
      if isSelected {
        btn.transform = CGAffineTransform(scaleX: 0.85, y: 0.85)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 0.3) {
          btn.transform = .identity
        }
      }
    }

    // Slide highlight to selected tab
    if currentSelectedIndex < tabButtons.count {
      let selectedBtn = tabButtons[currentSelectedIndex]
      let centerInTabsRow = selectedBtn.superview?.convert(selectedBtn.center, to: tabsRow) ?? selectedBtn.center
      UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0.8) {
        self.slidingHighlight.center.x = centerInTabsRow.x
      }
    }
  }

  // Position highlight to initial tab after layout — no animation on first pass
  private var hasLaidOutOnce = false
  override func layoutSubviews() {
    super.layoutSubviews()

    // Update shadow paths to match current bounds
    let pillRadius = pillContainer.layer.cornerRadius
    pillShadowHost.layer.shadowPath = UIBezierPath(
      roundedRect: pillShadowHost.bounds, cornerRadius: pillRadius
    ).cgPath
    toggleShadowHost.layer.shadowPath = UIBezierPath(
      roundedRect: toggleShadowHost.bounds, cornerRadius: toggleSize / 2
    ).cgPath

    // Update specular highlight width
    if let specular = pillContainer.layer.sublayers?.first(where: { $0.name == "specularHighlight" }) {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      specular.frame = CGRect(x: 0, y: 0, width: pillContainer.bounds.width, height: 1)
      CATransaction.commit()
    }

    if !tabButtons.isEmpty && currentSelectedIndex < tabButtons.count {
      let btn = tabButtons[currentSelectedIndex]
      // Convert button center from its superview (stack) to tabsRow coordinates
      let centerInTabsRow = btn.superview?.convert(btn.center, to: tabsRow) ?? btn.center
      if !hasLaidOutOnce {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        slidingHighlight.center.x = centerInTabsRow.x
        CATransaction.commit()
        hasLaidOutOnce = true
      } else {
        slidingHighlight.center.x = centerInTabsRow.x
      }
    }
  }
}

// MARK: - Water Ripple Effect

private func addRipple(to view: UIView, at point: CGPoint, color: UIColor = UIColor.white.withAlphaComponent(0.25)) {
  let ripple = CAShapeLayer()
  let startRadius: CGFloat = 4
  let endRadius = max(view.bounds.width, view.bounds.height)

  ripple.path = UIBezierPath(ovalIn: CGRect(
    x: point.x - startRadius, y: point.y - startRadius,
    width: startRadius * 2, height: startRadius * 2
  )).cgPath
  ripple.fillColor = color.cgColor
  ripple.opacity = 0
  view.layer.addSublayer(ripple)

  let scaleAnim = CABasicAnimation(keyPath: "path")
  scaleAnim.toValue = UIBezierPath(ovalIn: CGRect(
    x: point.x - endRadius, y: point.y - endRadius,
    width: endRadius * 2, height: endRadius * 2
  )).cgPath

  let opacityAnim = CAKeyframeAnimation(keyPath: "opacity")
  opacityAnim.values = [0.35, 0.15, 0.0]
  opacityAnim.keyTimes = [0.0, 0.5, 1.0]

  let group = CAAnimationGroup()
  group.animations = [scaleAnim, opacityAnim]
  group.duration = 0.45
  group.timingFunction = CAMediaTimingFunction(name: .easeOut)
  group.isRemovedOnCompletion = true

  CATransaction.begin()
  CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
  ripple.add(group, forKey: "ripple")
  CATransaction.commit()
}

// MARK: - Grid Press Gesture Recognizer

private class GridPressGestureRecognizer: UILongPressGestureRecognizer {
  var gridIndex: Int = 0

  override init(target: Any?, action: Selector?) {
    super.init(target: target, action: action)
    minimumPressDuration = 0.0
  }
}

// MARK: - UIColor Extensions

extension UIColor {
  convenience init(hex: Int) {
    let a = CGFloat((hex >> 24) & 0xFF) / 255.0
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    self.init(red: r, green: g, blue: b, alpha: a)
  }

}
