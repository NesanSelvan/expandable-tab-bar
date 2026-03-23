import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Native expandable tab bar plugin.
///
/// All rendering is done natively — iOS via UIKit (Swift), Android via
/// Android Views (Kotlin). No Flutter widgets are used for drawing.
///
/// Use [buildView] to create the native platform view, pass configuration
/// as a [Map], and receive callbacks via [onTabSelected], [onGridItemTapped],
/// and [onToggle].
///
/// ```dart
/// ExpandableTabBarPlugin.buildView(
///   config: {
///     'tabs': [
///       {'icon': 'house.fill', 'activeIcon': 'house.fill', 'label': 'Home'},
///       {'icon': 'envelope', 'activeIcon': 'envelope.fill', 'label': 'Mail'},
///     ],
///     'gridItems': [
///       {'icon': 'scissors', 'label': 'Trim'},
///       {'icon': 'crop', 'label': 'Crop'},
///     ],
///     'selectedIndex': 0,
///     'style': {
///       'backgroundColor': 0xCC1C1C1E,
///       'enableGlossyEffect': true,
///       'togglePosition': 'right',
///       'enableHapticFeedback': true,
///     },
///   },
///   onTabSelected: (index) => print('Tab $index'),
///   onGridItemTapped: (index) => print('Grid $index'),
///   onToggle: (expanded) => print('Expanded: $expanded'),
///   height: 400,
/// )
/// ```
class ExpandableTabBarPlugin {
  static const _viewType = 'expandable_tab_bar_view';

  /// Creates the native expandable tab bar platform view.
  ///
  /// [config] is a plain Map passed directly to the native side:
  /// ```
  /// {
  ///   'tabs': [{'icon': String, 'activeIcon': String?, 'label': String?}],
  ///   'gridItems': [{'icon': String, 'label': String}],
  ///   'selectedIndex': int,
  ///   'style': {
  ///     'backgroundColor': int (ARGB),
  ///     'activeTabBackgroundColor': int,
  ///     'inactiveIconColor': int,
  ///     'activeIconColor': int,
  ///     'toggleButtonIconColor': int,
  ///     'toggleButtonBackgroundColor': int,
  ///     'gridIconBackgroundColor': int,
  ///     'gridLabelColor': int,
  ///     'gridIconColor': int,
  ///     'enableGlossyEffect': bool,
  ///     'glossyBlurRadius': double,
  ///     'collapsedCornerRadius': double,
  ///     'expandedCornerRadius': double,
  ///     'gridItemCornerRadius': double,
  ///     'gridColumns': int,
  ///     'animationDurationMs': int,
  ///     'togglePosition': String ('left', 'right', 'none'),
  ///     'enableHapticFeedback': bool,
  ///   }
  /// }
  /// ```
  ///
  /// [onTabSelected] — called with the tab index when a tab is tapped.
  /// [onGridItemTapped] — called with the grid item index when tapped.
  /// [onToggle] — called with `true`/`false` when bar expands/collapses.
  /// [height] — the Flutter layout height for the native view.
  static Widget buildView({
    required Map<String, dynamic> config,
    ValueChanged<int>? onTabSelected,
    ValueChanged<int>? onGridItemTapped,
    ValueChanged<bool>? onToggle,
    double height = 400,
  }) {
    return _NativeTabBarView(
      config: config,
      onTabSelected: onTabSelected,
      onGridItemTapped: onGridItemTapped,
      onToggle: onToggle,
      height: height,
    );
  }
}

class _NativeTabBarView extends StatefulWidget {
  final Map<String, dynamic> config;
  final ValueChanged<int>? onTabSelected;
  final ValueChanged<int>? onGridItemTapped;
  final ValueChanged<bool>? onToggle;
  final double height;

  const _NativeTabBarView({
    required this.config,
    this.onTabSelected,
    this.onGridItemTapped,
    this.onToggle,
    required this.height,
  });

  @override
  State<_NativeTabBarView> createState() => _NativeTabBarViewState();
}

class _NativeTabBarViewState extends State<_NativeTabBarView> {
  MethodChannel? _channel;

  // State cache — only send changed props to native (like cupertino_native)
  int? _lastSelectedIndex;
  List<Map<String, dynamic>>? _lastTabs;
  List<Map<String, dynamic>>? _lastGridItems;
  Map<String, dynamic>? _lastStyle;

  void _onPlatformViewCreated(int viewId) {
    _channel = MethodChannel('expandable_tab_bar_view_$viewId');
    _channel!.setMethodCallHandler(_handleCall);
    // Cache initial state
    _lastSelectedIndex = widget.config['selectedIndex'] as int? ?? 0;
    _lastTabs = _extractTabs(widget.config);
    _lastGridItems = _extractGridItems(widget.config);
    _lastStyle = widget.config['style'] as Map<String, dynamic>?;
  }

  Future<dynamic> _handleCall(MethodCall call) async {
    switch (call.method) {
      case 'onTabSelected':
        widget.onTabSelected?.call(call.arguments as int);
      case 'onGridItemTapped':
        widget.onGridItemTapped?.call(call.arguments as int);
      case 'onToggle':
        widget.onToggle?.call(call.arguments as bool);
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _NativeTabBarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPropsToNative();
  }

  /// Only sends changed properties to native — avoids redundant updates.
  Future<void> _syncPropsToNative() async {
    final ch = _channel;
    if (ch == null) return;

    final newIndex = widget.config['selectedIndex'] as int? ?? 0;
    if (_lastSelectedIndex != newIndex) {
      await ch.invokeMethod('setSelectedIndex', {'index': newIndex});
      _lastSelectedIndex = newIndex;
    }

    final newStyle = widget.config['style'] as Map<String, dynamic>?;
    if (newStyle != null && !_mapEquals(newStyle, _lastStyle)) {
      await ch.invokeMethod('setStyle', newStyle);
      _lastStyle = Map<String, dynamic>.from(newStyle);
    }

    final newTabs = _extractTabs(widget.config);
    if (!_listMapEquals(newTabs, _lastTabs)) {
      await ch.invokeMethod('setItems', {
        'tabs': newTabs,
        'gridItems': _extractGridItems(widget.config),
        'selectedIndex': newIndex,
      });
      _lastTabs = newTabs;
      _lastGridItems = _extractGridItems(widget.config);
    } else {
      final newGridItems = _extractGridItems(widget.config);
      if (!_listMapEquals(newGridItems, _lastGridItems)) {
        await ch.invokeMethod('setItems', {
          'tabs': newTabs,
          'gridItems': newGridItems,
          'selectedIndex': newIndex,
        });
        _lastGridItems = newGridItems;
      }
    }
  }

  List<Map<String, dynamic>> _extractTabs(Map<String, dynamic> config) {
    final tabs = config['tabs'];
    if (tabs is List) return tabs.cast<Map<String, dynamic>>();
    return [];
  }

  List<Map<String, dynamic>> _extractGridItems(Map<String, dynamic> config) {
    final items = config['gridItems'];
    if (items is List) return items.cast<Map<String, dynamic>>();
    return [];
  }

  bool _mapEquals(Map<String, dynamic>? a, Map<String, dynamic>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }

  bool _listMapEquals(
    List<Map<String, dynamic>>? a,
    List<Map<String, dynamic>>? b,
  ) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_mapEquals(a[i], b[i])) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isIOS && !Platform.isAndroid) {
      return const SizedBox.shrink();
    }

    final gestureRecognizers = <Factory<OneSequenceGestureRecognizer>>{
      Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
    };

    return SizedBox(
      height: widget.height,
      child: Platform.isIOS
          ? UiKitView(
              viewType: ExpandableTabBarPlugin._viewType,
              creationParams: widget.config,
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onPlatformViewCreated,
              gestureRecognizers: gestureRecognizers,
            )
          : AndroidView(
              viewType: ExpandableTabBarPlugin._viewType,
              creationParams: widget.config,
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onPlatformViewCreated,
              gestureRecognizers: gestureRecognizers,
            ),
    );
  }
}
