import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:expandable_tab_bar/expandable_tab_bar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expandable Tab Bar Plugin Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final _pages = const [
    Center(child: Text('Home', style: TextStyle(fontSize: 24, color: Colors.white))),
    Center(child: Text('Messages', style: TextStyle(fontSize: 24, color: Colors.white))),
    Center(child: Text('Notifications', style: TextStyle(fontSize: 24, color: Colors.white))),
    Center(child: Text('Layers', style: TextStyle(fontSize: 24, color: Colors.white))),
  ];

  /// Builds tab config with both SF Symbol names (iOS) and codepoints (Android).
  static Map<String, dynamic> _tabIcon({
    required String sfSymbol,
    required String sfSymbolActive,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) => {
    // iOS uses SF Symbol names
    'icon': sfSymbol,
    'activeIcon': sfSymbolActive,
    // Android uses font codepoints
    'codePoint': icon.codePoint,
    'activeCodePoint': activeIcon.codePoint,
    'fontFamily': icon.fontFamily,
    'fontPackage': icon.fontPackage,
    'label': label,
  };

  static Map<String, dynamic> _gridIcon({
    required String sfSymbol,
    required IconData icon,
    required String label,
  }) => {
    'icon': sfSymbol,
    'codePoint': icon.codePoint,
    'fontFamily': icon.fontFamily,
    'fontPackage': icon.fontPackage,
    'label': label,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Page content with slide animation
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.3, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },
            child: SizedBox.expand(
              key: ValueKey(_selectedIndex),
              child: _pages[_selectedIndex],
            ),
          ),

          // Native expandable tab bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: ExpandableTabBarPlugin.buildView(
                config: {
                  'tabs': [
                    _tabIcon(sfSymbol: 'house', sfSymbolActive: 'house.fill', icon: CupertinoIcons.home, activeIcon: CupertinoIcons.house_fill, label: 'Home'),
                    _tabIcon(sfSymbol: 'envelope', sfSymbolActive: 'envelope.fill', icon: CupertinoIcons.envelope, activeIcon: CupertinoIcons.envelope_fill, label: 'Messages'),
                    _tabIcon(sfSymbol: 'bell', sfSymbolActive: 'bell.fill', icon: CupertinoIcons.bell, activeIcon: CupertinoIcons.bell_fill, label: 'Notifications'),
                    _tabIcon(sfSymbol: 'square.3.layers.3d', sfSymbolActive: 'square.3.layers.3d.top.filled', icon: CupertinoIcons.layers, activeIcon: CupertinoIcons.layers_fill, label: 'Layers'),
                  ],
                  'gridItems': [
                    _gridIcon(sfSymbol: 'scissors', icon: CupertinoIcons.scissors, label: 'Trim'),
                    _gridIcon(sfSymbol: 'crop', icon: CupertinoIcons.crop, label: 'Crop'),
                    _gridIcon(sfSymbol: 'wand.and.stars', icon: CupertinoIcons.wand_stars, label: 'Enhance'),
                    _gridIcon(sfSymbol: 'textformat', icon: CupertinoIcons.textformat, label: 'Text'),
                    _gridIcon(sfSymbol: 'music.note', icon: CupertinoIcons.music_note, label: 'Audio'),
                    _gridIcon(sfSymbol: 'speedometer', icon: CupertinoIcons.speedometer, label: 'Speed'),
                    _gridIcon(sfSymbol: 'doc.on.doc', icon: CupertinoIcons.doc_on_doc, label: 'Duplicate'),
                    _gridIcon(sfSymbol: 'arrow.uturn.backward', icon: CupertinoIcons.arrow_uturn_left, label: 'Undo'),
                    _gridIcon(sfSymbol: 'square.and.arrow.up', icon: CupertinoIcons.share, label: 'Share'),
                    _gridIcon(sfSymbol: 'bookmark', icon: CupertinoIcons.bookmark, label: 'Save'),
                    _gridIcon(sfSymbol: 'trash', icon: CupertinoIcons.delete, label: 'Delete'),
                  ],
                  'selectedIndex': _selectedIndex,
                  'style': {
                    'togglePosition': 'right',
                    'enableGlossyEffect': true,
                    'enableHapticFeedback': true,
                  },
                },
                onTabSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                onGridItemTapped: (index) {
                  debugPrint('Grid item $index tapped');
                },
                onToggle: (isExpanded) {
                  debugPrint('Tab bar expanded: $isExpanded');
                },
                height: 400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
