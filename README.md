# Expandable Tab Bar

A customizable floating bottom tab bar for Flutter that expands into an action grid with smooth animations.

## Features

- Floating pill-shaped bottom tab bar
- Smooth expand/collapse animation into an action grid
- Animated +/x toggle button with rotation
- Fully customizable colors, sizes, and animations
- Zero external dependencies — pure Flutter
- Works on both iOS and Android

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  expandable_tab_bar: ^0.0.1
```

## Usage

```dart
import 'package:expandable_tab_bar/expandable_tab_bar.dart';

ExpandableTabBar(
  selectedIndex: 0,
  onTabSelected: (index) {
    // Handle tab selection
  },
  tabs: const [
    ExpandableTabBarItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: 'Home',
    ),
    ExpandableTabBarItem(
      icon: Icons.mail_outline,
      activeIcon: Icons.mail,
      label: 'Messages',
    ),
  ],
  gridItems: [
    ExpandableGridItem(
      icon: Icons.content_cut,
      label: 'Trim',
      onTap: () {},
    ),
    ExpandableGridItem(
      icon: Icons.crop,
      label: 'Crop',
      onTap: () {},
    ),
  ],
)
```

## Customization

Use `ExpandableTabBarStyle` to customize the appearance:

```dart
ExpandableTabBar(
  style: ExpandableTabBarStyle(
    backgroundColor: Color(0xFF1C1C1E),
    activeTabBackgroundColor: Color(0xFF3A3A3C),
    activeIconColor: Colors.white,
    inactiveIconColor: Colors.grey,
    animationDuration: Duration(milliseconds: 350),
    animationCurve: Curves.easeInOutCubic,
    gridCrossAxisCount: 4,
  ),
  // ...
)
```

## API Reference

### ExpandableTabBar

| Property | Type | Description |
|---|---|---|
| `tabs` | `List<ExpandableTabBarItem>` | Tab icons in collapsed bar |
| `gridItems` | `List<ExpandableGridItem>` | Action items in expanded grid |
| `selectedIndex` | `int` | Currently selected tab |
| `onTabSelected` | `ValueChanged<int>?` | Tab selection callback |
| `style` | `ExpandableTabBarStyle` | Visual customization |
| `onToggle` | `ValueChanged<bool>?` | Expand/collapse callback |

### ExpandableTabBarItem

| Property | Type | Description |
|---|---|---|
| `icon` | `IconData` | Default icon |
| `activeIcon` | `IconData?` | Icon when selected |
| `label` | `String?` | Accessibility label |
| `onTap` | `VoidCallback?` | Tap callback |

### ExpandableGridItem

| Property | Type | Description |
|---|---|---|
| `icon` | `IconData` | Action icon |
| `label` | `String` | Label below icon |
| `iconBackgroundColor` | `Color?` | Custom background |
| `onTap` | `VoidCallback?` | Tap callback |

## License

MIT License - see [LICENSE](LICENSE) for details.
