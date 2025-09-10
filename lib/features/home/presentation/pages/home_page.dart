// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart'; // Add this import
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
// import 'package:my_study_home/features/friends/presentation/pages/friends_page.dart';
// import 'package:my_study_home/features/home/presentation/components/my_navigation_bar.dart';
// import 'package:my_study_home/features/home/presentation/pages/main_page.dart';
// import 'package:my_study_home/features/profile/presentation/pages/profile_page.dart';
// import 'package:my_study_home/features/todo/presentation/pages/todo.dart';

// class HomePage extends StatefulWidget {
//   const HomePage({super.key});

//   @override
//   State<HomePage> createState() => _HomePageState();
// }

// class _HomePageState extends State<HomePage> {
//   int _selectedIndex = 0;

//   void _onItemTapped(int index) {
//     if (_selectedIndex != index) {
//       HapticFeedback.selectionClick(); // Trigger haptic feedback
//       setState(() => _selectedIndex = index);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final user = context.watch<AuthCubit>().currentUser;

//     if (user == null) {
//       return const Scaffold(body: Center(child: CircularProgressIndicator()));
//     }

//     final uid = user.uid;

//     return Scaffold(
//       body: IndexedStack(
//         index: _selectedIndex,
//         children: [
//           const FriendsPage(),
//           const MainPage(),
//           TodoPage(),
//           ProfilePage(uid: uid),
//         ],
//       ),
//       bottomNavigationBar: MyNavigationBar(
//         currentIndex: _selectedIndex,
//         onTap: _onItemTapped,
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_study_home/features/friends/presentation/pages/friends_page.dart';
import 'package:my_study_home/features/home/presentation/components/my_navigation_bar.dart';
import 'package:my_study_home/features/home/presentation/pages/main_page.dart';
import 'package:my_study_home/features/profile/presentation/pages/profile_page.dart';
import 'package:my_study_home/features/todo/presentation/pages/todo.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    if (_selectedIndex != index) {
      HapticFeedback.selectionClick(); // Trigger haptic feedback
      setState(() => _selectedIndex = index);
    }
  }

  // Replace this with your actual UID logic if needed
  final String dummyUserId = "123456";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          const FriendsPage(),
          const MainPage(),
          TodoPage(),
          ProfilePage(uid: dummyUserId),
        ],
      ),
      bottomNavigationBar: MyNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
