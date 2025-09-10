// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
// import 'package:my_study_home/features/pomodoro/presentation/components/live_study_tile.dart';
// import 'package:my_study_home/features/profile/presentation/cubits/profile_cubit.dart';
// import 'package:my_study_home/features/profile/presentation/pages/profile_page.dart';
// import 'package:my_study_home/features/search_repo.dart/presentation/pages/search_page.dart';

// import 'package:share_plus/share_plus.dart';

// class FriendsPage extends StatefulWidget {
//   const FriendsPage({super.key});

//   @override
//   State<FriendsPage> createState() => _FriendsPageState();
// }

// class _FriendsPageState extends State<FriendsPage> {
//   List<String> mutuals = [];
//   bool isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadMutualFriends();
//   }

//   Future<void> _loadMutualFriends() async {
//     final uid = context.read<AuthCubit>().currentUser?.uid;

//     if (uid == null) return;

//     try {
//       final user = await context.read<ProfileCubit>().getUserProfile(uid);

//       final followers = user!.followers;
//       final following = user.following;

//       final mutualSet = followers.toSet().intersection(following.toSet());

//       setState(() {
//         mutuals = mutualSet.toList();
//         isLoading = false;
//       });
//     } catch (e) {
//       print('Error loading mutual friends: $e');
//       setState(() => isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       /*appBar: AppBar(
//           title: const Text("Mutual Friends"),
//           actions: [
//             IconButton(
//               icon: const Icon(Icons.search),
//               onPressed: () {
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(builder: (context) => const SearchPage()),
//                 );
//               },
//             ),
//           ],
//         ),
//         */
//       appBar: PreferredSize(
//         preferredSize: const Size.fromHeight(80), // adjust height as needed
//         child: AppBar(
//           automaticallyImplyLeading: false, // if you don't want a back button
//           backgroundColor: Colors.brown,
//           flexibleSpace: SafeArea(
//             child: Column(
//               children: [
//                 const Text(
//                   'Mutual Friends',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     TextButton(
//                       onPressed: () => Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (context) => const SearchPage(),
//                         ),
//                       ),
//                       child: const Text(
//                         'Search Users',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                     ),
//                     const SizedBox(width: 16),
//                     TextButton(
//                       onPressed: () {
//                         Share.share(
//                           'Hey! Join me on this awesome study app! Download it here: https://yourapp.link',
//                           subject: 'Join me on StudyApp!',
//                         );
//                       },
//                       child: const Text(
//                         'Invite Friends',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//       body: isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : mutuals.isEmpty
//           ? const Center(
//               child: Text(
//                 "No mutual followers yet. \nInvite friends and start studying together!",
//                 textAlign: TextAlign.center,
//               ),
//             )
//           : Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Padding(
//                   padding: EdgeInsets.only(left: 10, top: 8),
//                   child: Text(
//                     "See who’s hitting the books today!",
//                     style: TextStyle(
//                       fontWeight: FontWeight.bold,
//                       color: Colors.brown,
//                     ),
//                   ),
//                 ),
//                 Expanded(
//                   child: GridView.count(
//                     crossAxisCount: 3,
//                     crossAxisSpacing: 8,
//                     mainAxisSpacing: 8,
//                     childAspectRatio: 0.8,
//                     padding: const EdgeInsets.all(12),
//                     children: mutuals.map((uid) {
//                       return GestureDetector(
//                         onTap: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (context) => ProfilePage(uid: uid),
//                             ),
//                           );
//                         },
//                         child: LiveStudyTile(uid: uid, showViewProfile: true),
//                       );
//                     }).toList(),
//                   ),
//                 ),
//               ],
//             ),
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:my_study_home/features/pomodoro/presentation/components/live_study_tile.dart';
import 'package:my_study_home/features/profile/presentation/pages/profile_page.dart';
import 'package:my_study_home/features/search_repo.dart/presentation/pages/search_page.dart';
import 'package:share_plus/share_plus.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  List<String> mutuals = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMutualFriends();
  }

  Future<void> _loadMutualFriends() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();

      final followers = List<String>.from(userDoc.data()?['followers'] ?? []);
      final following = List<String>.from(userDoc.data()?['following'] ?? []);

      final mutualSet = followers.toSet().intersection(following.toSet());

      setState(() {
        mutuals = mutualSet.toList();
        isLoading = false;
      });
    } catch (e) {
      print('Error loading mutual friends: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.brown,
          flexibleSpace: SafeArea(
            child: Column(
              children: [
                const Text(
                  'Mutual Friends',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SearchPage()),
                      ),
                      child: const Text('Search Users', style: TextStyle(color: Colors.white)),
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                      onPressed: () {
                        Share.share(
                          'Hey! Join me on this awesome study app! Download it here: https://yourapp.link',
                          subject: 'Join me on StudyApp!',
                        );
                      },
                      child: const Text('Invite Friends', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : mutuals.isEmpty
              ? const Center(
                  child: Text(
                    "No mutual followers yet. \nInvite friends and start studying together!",
                    textAlign: TextAlign.center,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 10, top: 8),
                      child: Text(
                        "See who’s hitting the books today!",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.brown,
                        ),
                      ),
                    ),
                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.8,
                        padding: const EdgeInsets.all(12),
                        children: mutuals.map((uid) {
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => ProfilePage(uid: uid)),
                              );
                            },
                            child: LiveStudyTile(uid: uid, showViewProfile: true),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
    );
  }
}
