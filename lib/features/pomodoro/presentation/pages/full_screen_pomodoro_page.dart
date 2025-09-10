// LATEST VER
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:my_study_home/features/currency/presentation/cubits/currency_cubit.dart';
import 'package:my_study_home/features/pomodoro/presentation/components/live_study_tile.dart';
import 'package:my_study_home/features/pomodoro/presentation/cubits/pomodoro_cubit.dart';
import 'package:my_study_home/features/pomodoro/presentation/cubits/pomodoro_state.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_cubit.dart';

class FullscreenPomodoroPage extends StatefulWidget {
  const FullscreenPomodoroPage({super.key});

  @override
  State<FullscreenPomodoroPage> createState() => _FullscreenPomodoroPageState();
}

class _FullscreenPomodoroPageState extends State<FullscreenPomodoroPage> {
  bool _drawerOpen = true;
  List<String> mutuals = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMutualFriends();

    // Timer is already started from TimerSetupPage, no need to start again
  }

  Future<void> _loadMutualFriends() async {
    final uid = context.read<AuthCubit>().currentUser?.uid;
    if (uid == null) return;

    try {
      final user = await context.read<ProfileCubit>().getUserProfile(uid);
      final followers = user!.followers;
      final following = user.following;
      final mutualSet = followers.toSet().intersection(following.toSet());

      setState(() {
        mutuals = mutualSet.toList();
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching mutuals in Pomodoro: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.tertiary,
      body: BlocBuilder<PomodoroCubit, PomodoroState>(
        builder: (context, state) {
          final mins = (state.remaining ~/ 60).toString().padLeft(2, '0');
          final secs = (state.remaining % 60).toString().padLeft(2, '0');

          return Column(
            children: [
              const SizedBox(height: 55),

              Text(
                "$mins:$secs",
                style: const TextStyle(
                  fontSize: 74,
                  fontWeight: FontWeight.w500,
                  color: Colors.brown,
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BlocBuilder<PomodoroCubit, PomodoroState>(
                    builder: (context, state) {
                      final earnedCoins = state.earnedCoins;
                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.tertiary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Earned: $earnedCoins coins',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.brown,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 25),
                  // ElevatedButton(
                  //   onPressed: () async {
                  //     final earned = await context
                  //         .read<PomodoroCubit>()
                  //         .stopTimer(save: true);
                  //     await context.read<CurrencyCubit>().addCoins(earned);
                  //     Navigator.pop(context);
                  //   },
                  //   child: const Text("End Session"),
                  // ),
                ],
              ),

              const SizedBox(height: 10),

              // Image placeholder
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15.0),
                  child: Image.asset('lib/assets/Placeholder.png'),
                ),
              ),

              // Animated Drawer
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _drawerOpen ? 250 : 60,
                curve: Curves.easeInOut,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 26,
                        right: 26,
                        bottom: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Mutual Friends',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.brown,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              _drawerOpen
                                  ? Icons.keyboard_arrow_down
                                  : Icons.keyboard_arrow_up,
                              size: 28,
                              color: Colors.brown,
                            ),
                            onPressed: () {
                              setState(() {
                                _drawerOpen = !_drawerOpen;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    if (_drawerOpen)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: GridView.count(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.8,
                            physics: const BouncingScrollPhysics(),
                            children: mutuals
                                .map((uid) => LiveStudyTile(uid: uid))
                                .toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
