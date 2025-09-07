import 'package:attendance_manager_app/providers/record_browser_provider.dart';
import 'package:attendance_manager_app/ui/screens/home_screen.dart';
import 'package:attendance_manager_app/ui/screens/record_browser_screen.dart';
import 'package:attendance_manager_app/ui/screens/schedule_screen.dart';
import 'package:attendance_manager_app/ui/screens/subjects_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    SubjectsScreen(),
    ScheduleScreen(),
    RecordBrowserScreen(),
  ];

  void _onItemTapped(int index) {
    // If the user is navigating to the general browser tab from another tab,
    // clear any filters that might have been set from a specific context (like 'View History').
    if (_selectedIndex != index && index == 3) {
      context.read<RecordBrowserProvider>().clearFilters();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed, // Ensures all labels are visible
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.today_outlined),
            activeIcon: Icon(Icons.today),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.class_outlined),
            activeIcon: Icon(Icons.class_),
            label: 'Subjects',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.manage_search_outlined),
            activeIcon: Icon(Icons.manage_search),
            label: 'Browser',
          ),
        ],
      ),
    );
  }
}
