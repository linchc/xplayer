import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'home_screen.dart';
import 'files_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const LibraryScreen(),
    const FilesScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isTv = constraints.maxWidth > 900;
        
        if (isTv) {
          // TV Layout: Sidebar
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: Colors.black,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  unselectedIconTheme: const IconThemeData(color: Colors.white60),
                  selectedIconTheme: const IconThemeData(color: CupertinoColors.activeBlue),
                  unselectedLabelTextStyle: const TextStyle(color: Colors.white60),
                  selectedLabelTextStyle: const TextStyle(color: CupertinoColors.activeBlue),
                  destinations: const [
                    NavigationRailDestination(icon: Icon(CupertinoIcons.house), label: Text('首页')),
                    NavigationRailDestination(icon: Icon(CupertinoIcons.play_rectangle), label: Text('资料库')),
                    NavigationRailDestination(icon: Icon(CupertinoIcons.folder), label: Text('文件')),
                    NavigationRailDestination(icon: Icon(CupertinoIcons.settings), label: Text('设置')),
                  ],
                ),
                const VerticalDivider(width: 1, thickness: 1, color: Colors.white10),
                Expanded(child: _screens[_selectedIndex]),
              ],
            ),
          );
        } else {
          // Mobile Layout: Bottom Bar
          return Scaffold(
            body: _screens[_selectedIndex],
            bottomNavigationBar: CupertinoTabBar(
              currentIndex: _selectedIndex,
              onTap: (i) => setState(() => _selectedIndex = i),
              activeColor: CupertinoColors.activeBlue,
              backgroundColor: Colors.white.withOpacity(0.8),
              items: const [
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.house_fill), label: '首页'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.play_rectangle_fill), label: '资料库'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.folder_fill), label: '文件'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.settings), label: '设置'),
              ],
            ),
          );
        }
      },
    );
  }
}

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('资料库')));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('设置')));
}
