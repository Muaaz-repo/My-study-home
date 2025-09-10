// import 'package:flutter/material.dart';
// import 'package:my_study_home/features/currency/presentation/components/currency_box.dart';
// import 'package:my_study_home/features/pomodoro/presentation/pages/timer_setup_page.dart';

// class MainPage extends StatelessWidget {
//   const MainPage({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: SafeArea(
//         child: Center(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 15.0),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     CurrencyBox(),
//                     Text(
//                       '🪑',
//                       style: TextStyle(fontSize: 24),
//                     ), // click on this to open decorator
//                   ],
//                 ),
//               ),
//               Expanded(
//                 child: Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 15.0),
//                   child: InteractiveViewer(
//                     panEnabled: true,
//                     scaleEnabled: true,
//                     minScale: 0.5,
//                     maxScale: 5.0,
//                     child: Image.asset('lib/assets/Placeholder.png'),
//                   ),
//                 ),
//               ),
// Center(
//   child: ElevatedButton(
//     onPressed: () {
//       Navigator.push(
//         context,
//         MaterialPageRoute(builder: (_) => const TimerSetupPage()),
//       );
//     },
//     child: const Text("Start Session"),
//   ),
// ),
//               SizedBox(height: 20),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

//....>>>>>>>>>>>>>>>>.......>>>>>>>>>>........>>>>>>>>>......>>>>>>>>>>>>>>>>>>>

import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:my_study_home/features/auth/presentation/pages/auth_page.dart';
import 'package:my_study_home/features/home/presentation/pages/isometric_room.dart';
import 'package:my_study_home/features/home/presentation/pages/room_view.dart';

class MainPage extends StatelessWidget {
  const MainPage({super.key});

  Stream<List<Map<String, dynamic>>> roomStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .orderBy('savedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            final data = doc.data();
            return {
              'roomNumber': index + 1,
              'roomId': doc.id,
              'savedAt': data['savedAt'],
            };
          }).toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Rooms'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              // After logout, navigate to login screen or home
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const AuthPage()),
                (Route<dynamic> route) => false,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: roomStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text("Something went wrong"));
                  }

                  final rooms = snapshot.data ?? [];

                  if (rooms.isEmpty) {
                    return const Center(child: Text("No room data found"));
                  }

                  return ListView.builder(
                    itemCount: rooms.length,
                    itemBuilder: (context, index) {
                      final room = rooms[index];
                      final savedAt = (room['savedAt'] as Timestamp?)?.toDate();
                      final formattedDate = savedAt != null
                          ? "${savedAt.day}/${savedAt.month}/${savedAt.year} ${savedAt.hour}:${savedAt.minute.toString().padLeft(2, '0')}"
                          : "Unknown date";

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          tileColor: const Color.fromARGB(255, 172, 123, 105),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          title: Text(
                            "Room ${room['roomNumber']}",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text("Saved At: $formattedDate"),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RoomView(roomId: room['roomId']),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const IsometricRoomScreen(),
                    ),
                  );
                },
                child: const Text("Start Session"),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
