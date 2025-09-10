// custom_bottom_nav.dart
import 'package:flutter/material.dart';

class MyNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const MyNavigationBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Wrap BottomNavigationBar with Theme to remove splash/ripple
    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: currentIndex,
        onTap: onTap,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.home), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
        ],
        selectedItemColor: Colors.brown,
        unselectedItemColor: Colors.brown[200],
        showSelectedLabels: false,
        showUnselectedLabels: false,
        enableFeedback: false,
        mouseCursor: SystemMouseCursors.basic,
        backgroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }
}
