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
      if call.method == "updateConfig", let newArgs = call.arguments as? [String: Any] {
        let newIndex = newArgs["selectedIndex"] as? Int ?? 0
        let oldIndex = self?.tabBarView.currentSelectedIndex ?? 0
        if newIndex != oldIndex {
          self?.tabBarView.updateSelectedIndex(newIndex)
        }
        result(nil)
      } else {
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
  // Toggle circle (separate from pill)
  private let toggleCircle = UIButton(type: .system)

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

  // MARK: - Build UI

  private func buildUI() {
    backgroundColor = .clear
    computeExpandedHeight()

    let showToggle = style.togglePosition != "none" && !gridItems.isEmpty
    let isLeft = style.togglePosition == "left"

    // --- Pill ---
    pillContainer.translatesAutoresizingMaskIntoConstraints = false
    pillContainer.clipsToBounds = true
    pillContainer.layer.cornerRadius = style.collapsedRadius
    pillContainer.layer.cornerCurve = .continuous
    pillContainer.layer.borderWidth = 0.5
    pillContainer.layer.borderColor = UIColor.white.withAlphaComponent(0.1).cgColor
    addSubview(pillContainer)

    pillHeightConstraint = pillContainer.heightAnchor.constraint(equalToConstant: barHeight)

    var constraints: [NSLayoutConstraint] = [
      pillHeightConstraint,
      pillContainer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
    ]

    if showToggle && isLeft {
      constraints.append(pillContainer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin + toggleSize + gap))
      constraints.append(pillContainer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
    } else if showToggle {
      constraints.append(pillContainer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
      constraints.append(pillContainer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -(sideMargin + toggleSize + gap)))
    } else {
      constraints.append(pillContainer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
      constraints.append(pillContainer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
    }
    NSLayoutConstraint.activate(constraints)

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

  private func setupPillBackground() {
    if style.enableGlossy {
      addLiquidGlass(to: pillContainer, bgColor: style.backgroundColor)
    } else {
      pillContainer.backgroundColor = style.backgroundColor
    }
  }

  /// Adds liquid glass layers to a view: blur → tint → specular highlight → edge gradient → inner glow border
  private func addLiquidGlass(to container: UIView, bgColor: UIColor) {
    // 1. Frosted blur backdrop
    let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    blur.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(blur)
    NSLayoutConstraint.activate([
      blur.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      blur.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      blur.topAnchor.constraint(equalTo: container.topAnchor),
      blur.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    blurView = blur

    // 2. Tinted overlay
    let tint = UIView()
    tint.backgroundColor = bgColor.withAlphaComponent(0.35)
    tint.translatesAutoresizingMaskIntoConstraints = false
    blur.contentView.addSubview(tint)
    NSLayoutConstraint.activate([
      tint.leadingAnchor.constraint(equalTo: blur.contentView.leadingAnchor),
      tint.trailingAnchor.constraint(equalTo: blur.contentView.trailingAnchor),
      tint.topAnchor.constraint(equalTo: blur.contentView.topAnchor),
      tint.bottomAnchor.constraint(equalTo: blur.contentView.bottomAnchor),
    ])

    // 3. Specular highlight (top half bright sheen)
    let specular = LiquidSpecularView()
    specular.translatesAutoresizingMaskIntoConstraints = false
    specular.isUserInteractionEnabled = false
    container.addSubview(specular)
    NSLayoutConstraint.activate([
      specular.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      specular.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      specular.topAnchor.constraint(equalTo: container.topAnchor),
      specular.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    // 4. Gradient border (brighter on top, fades to transparent)
    container.layer.borderWidth = 0.75
    container.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor

    // 5. Inner glow (subtle top highlight line)
    let innerGlow = CAGradientLayer()
    innerGlow.colors = [
      UIColor.white.withAlphaComponent(0.12).cgColor,
      UIColor.clear.cgColor,
    ]
    innerGlow.locations = [0.0, 1.0]
    innerGlow.startPoint = CGPoint(x: 0.5, y: 0)
    innerGlow.endPoint = CGPoint(x: 0.5, y: 0.15)
    innerGlow.frame = container.bounds
    innerGlow.cornerRadius = container.layer.cornerRadius
    container.layer.addSublayer(innerGlow)

    // Keep inner glow updated
    container.tag = 999
    DispatchQueue.main.async {
      innerGlow.frame = container.bounds
    }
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

    // Sliding highlight (goes behind the tabs) — wide horizontal pill with liquid glass
    let highlightHeight = barHeight - 6
    let highlightWidth = barHeight + 10
    slidingHighlight.backgroundColor = style.activeTabBgColor.withAlphaComponent(style.enableGlossy ? 0.5 : 1.0)
    slidingHighlight.layer.cornerRadius = highlightHeight / 2
    slidingHighlight.layer.cornerCurve = .continuous
    slidingHighlight.clipsToBounds = true
    slidingHighlight.translatesAutoresizingMaskIntoConstraints = false
    if style.enableGlossy {
      slidingHighlight.layer.borderWidth = 0.5
      slidingHighlight.layer.borderColor = UIColor.white.withAlphaComponent(0.1).cgColor
      let spec = LiquidSpecularView()
      spec.translatesAutoresizingMaskIntoConstraints = false
      spec.isUserInteractionEnabled = false
      slidingHighlight.addSubview(spec)
      NSLayoutConstraint.activate([
        spec.leadingAnchor.constraint(equalTo: slidingHighlight.leadingAnchor),
        spec.trailingAnchor.constraint(equalTo: slidingHighlight.trailingAnchor),
        spec.topAnchor.constraint(equalTo: slidingHighlight.topAnchor),
        spec.bottomAnchor.constraint(equalTo: slidingHighlight.bottomAnchor),
      ])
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

    // Use UICollectionView-like manual layout with stack views per row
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
          // Empty spacer for incomplete rows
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
    if style.enableGlossy {
      toggleCircle.backgroundColor = style.toggleBgColor.withAlphaComponent(0.5)
      toggleCircle.layer.borderWidth = 0.75
      toggleCircle.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
      // Add specular overlay to toggle
      let spec = LiquidSpecularView()
      spec.translatesAutoresizingMaskIntoConstraints = false
      spec.isUserInteractionEnabled = false
      spec.layer.cornerRadius = toggleSize / 2
      spec.clipsToBounds = true
      toggleCircle.addSubview(spec)
      NSLayoutConstraint.activate([
        spec.leadingAnchor.constraint(equalTo: toggleCircle.leadingAnchor),
        spec.trailingAnchor.constraint(equalTo: toggleCircle.trailingAnchor),
        spec.topAnchor.constraint(equalTo: toggleCircle.topAnchor),
        spec.bottomAnchor.constraint(equalTo: toggleCircle.bottomAnchor),
      ])
    } else {
      toggleCircle.backgroundColor = style.toggleBgColor
      toggleCircle.layer.borderWidth = 0.5
      toggleCircle.layer.borderColor = UIColor.white.withAlphaComponent(0.1).cgColor
    }

    let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .medium)
    toggleCircle.setImage(UIImage(systemName: "plus", withConfiguration: config), for: .normal)
    toggleCircle.tintColor = style.toggleIconColor
    toggleCircle.addTarget(self, action: #selector(toggleTapped), for: .touchUpInside)
    toggleCircle.addTarget(self, action: #selector(togglePressDown), for: .touchDown)
    toggleCircle.addTarget(self, action: #selector(togglePressUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    addSubview(toggleCircle)

    var tc: [NSLayoutConstraint] = [
      toggleCircle.widthAnchor.constraint(equalToConstant: toggleSize),
      toggleCircle.heightAnchor.constraint(equalToConstant: toggleSize),
      toggleCircle.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
    ]
    if isLeft {
      tc.append(toggleCircle.leadingAnchor.constraint(equalTo: leadingAnchor, constant: sideMargin))
    } else {
      tc.append(toggleCircle.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -sideMargin))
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

    // Icon background with liquid glass
    let iconBg = UIView()
    iconBg.backgroundColor = style.gridIconBgColor.withAlphaComponent(style.enableGlossy ? 0.5 : 1.0)
    iconBg.layer.cornerRadius = style.gridItemRadius
    iconBg.layer.cornerCurve = .continuous
    iconBg.clipsToBounds = true
    iconBg.translatesAutoresizingMaskIntoConstraints = false
    iconBg.tag = 100
    if style.enableGlossy {
      iconBg.layer.borderWidth = 0.5
      iconBg.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
      let spec = LiquidSpecularView()
      spec.translatesAutoresizingMaskIntoConstraints = false
      spec.isUserInteractionEnabled = false
      iconBg.addSubview(spec)
      // Constraints added after iconBg is in hierarchy
      DispatchQueue.main.async {
        spec.leadingAnchor.constraint(equalTo: iconBg.leadingAnchor).isActive = true
        spec.trailingAnchor.constraint(equalTo: iconBg.trailingAnchor).isActive = true
        spec.topAnchor.constraint(equalTo: iconBg.topAnchor).isActive = true
        spec.bottomAnchor.constraint(equalTo: iconBg.bottomAnchor).isActive = true
      }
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

  @objc private func togglePressDown() {
    UIView.animate(withDuration: 0.1) {
      self.toggleCircle.backgroundColor = self.style.toggleBgColor.lighter(by: 0.15)
      self.toggleCircle.transform = self.toggleCircle.transform.scaledBy(x: 0.92, y: 0.92)
    }
  }

  @objc private func togglePressUp() {
    let angle: CGFloat = isExpanded ? .pi / 4 : 0
    UIView.animate(withDuration: 0.2) {
      self.toggleCircle.backgroundColor = self.style.toggleBgColor
      self.toggleCircle.transform = CGAffineTransform(rotationAngle: angle)
    }
  }

  @objc private func gridItemTapped(_ gesture: UITapGestureRecognizer) {
    guard let v = gesture.view else { return }
    if style.enableHaptic {
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    let touchPoint = gesture.location(in: v)
    if let iconBg = v.viewWithTag(100) {
      let pointInIcon = v.convert(touchPoint, to: iconBg)
      addRipple(to: iconBg, at: pointInIcon)
    }
    channel.invokeMethod("onGridItemTapped", arguments: v.tag)
  }

  @objc private func gridItemPressed(_ gesture: GridPressGestureRecognizer) {
    guard let cell = gesture.view else { return }
    let iconBg = cell.viewWithTag(100)
    let highlightColor = style.gridIconBgColor.lighter(by: 0.15)

    switch gesture.state {
    case .began:
      UIView.animate(withDuration: 0.1) {
        iconBg?.backgroundColor = highlightColor
        cell.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
      }
    case .ended, .cancelled, .failed:
      UIView.animate(withDuration: 0.2) {
        iconBg?.backgroundColor = self.style.gridIconBgColor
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

    UIView.animate(
      withDuration: style.animationDuration,
      delay: 0,
      usingSpringWithDamping: 0.85,
      initialSpringVelocity: 0.5,
      options: .curveEaseInOut
    ) {
      self.pillHeightConstraint.constant = targetH
      self.pillContainer.layer.cornerRadius = targetR
      self.tabsRow.alpha = self.isExpanded ? 0 : 1
      self.gridOverlay.alpha = self.isExpanded ? 1 : 0
      self.toggleCircle.transform = CGAffineTransform(rotationAngle: angle)
      self.superview?.layoutIfNeeded()
    }
  }

  private func updateTabSelection() {
    for (index, btn) in tabButtons.enumerated() {
      let isSelected = index == currentSelectedIndex
      let tab = tabs[index]
      let iconName = (isSelected ? tab.activeIcon : nil) ?? tab.icon
      let symConfig = UIImage.SymbolConfiguration(pointSize: tabIconSize, weight: .medium)

      UIView.animate(withDuration: 0.25, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5) {
        btn.tintColor = isSelected ? self.style.activeIconColor : self.style.inactiveIconColor
        btn.setImage(UIImage(systemName: iconName, withConfiguration: symConfig), for: .normal)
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

// MARK: - Liquid Glass Specular Highlight

private class LiquidSpecularView: UIView {
  override class var layerClass: AnyClass { CAGradientLayer.self }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let g = layer as? CAGradientLayer else { return }

    // Specular: bright top edge → subtle mid → slight bottom reflection
    g.colors = [
      UIColor.white.withAlphaComponent(0.14).cgColor,  // top edge shine
      UIColor.white.withAlphaComponent(0.05).cgColor,  // upper glow
      UIColor.clear.cgColor,                            // transparent middle
      UIColor.white.withAlphaComponent(0.02).cgColor,  // subtle bottom reflection
    ]
    g.locations = [0.0, 0.15, 0.6, 1.0]
    g.startPoint = CGPoint(x: 0.5, y: 0)
    g.endPoint = CGPoint(x: 0.5, y: 1)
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

  func lighter(by amount: CGFloat) -> UIColor {
    var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    if getHue(&h, saturation: &s, brightness: &b, alpha: &a) {
      return UIColor(hue: h, saturation: s, brightness: min(b + amount, 1.0), alpha: a)
    }
    return self
  }
}
