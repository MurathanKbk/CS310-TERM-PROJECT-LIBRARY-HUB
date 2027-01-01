import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/last_tab.dart';

import '../books/books_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../rooms/rooms_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.userId});

  final String userId;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final _lastTab = LastTab(widget.userId);
  int _index = 0;
  bool _selected = false;

  @override
  void initState() {
    super.initState();
    _restoreTab();
  }

  Future<void> _restoreTab() async {
    final index = await _lastTab.load(_tabs.length);
    if (!mounted || _selected || index == _index) return;
    setState(() => _index = index);
  }

  void _selectTab(int index) {
    _selected = true;
    setState(() => _index = index);
    unawaited(_lastTab.save(index));
  }

  static const _tabs = <Widget>[
    HomeScreen(),
    BooksScreen(),
    RoomsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Books',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
