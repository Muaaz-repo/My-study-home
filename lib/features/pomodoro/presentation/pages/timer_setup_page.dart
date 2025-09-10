import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:my_study_home/features/pomodoro/presentation/cubits/pomodoro_cubit.dart';
import 'package:my_study_home/features/pomodoro/presentation/pages/full_screen_pomodoro_page.dart';

class TimerSetupPage extends StatefulWidget {
  const TimerSetupPage({super.key});

  @override
  State<TimerSetupPage> createState() => _TimerSetupPageState();
}

class _TimerSetupPageState extends State<TimerSetupPage> {
  int _minutes = 25;

  void _showTimePickerBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        int tempMinutes = _minutes;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Set Study Duration",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),

                  // Minutes slider only
                  Text(
                    "Minutes: $tempMinutes",
                    style: const TextStyle(fontSize: 16),
                  ),
                  Slider(
                    value: tempMinutes.toDouble(),
                    min: 0,
                    max: 55,
                    divisions: 11,
                    label: "$tempMinutes min",
                    onChanged: (val) =>
                        setModalState(() => tempMinutes = val.toInt()),
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _minutes = tempMinutes;
                      });
                      Navigator.pop(context);
                    },
                    child: const Text("Confirm"),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // void _startSession() {
  //   final totalMinutes = _minutes;
  //   Navigator.pushReplacement(
  //     context,
  //     MaterialPageRoute(
  //       builder: (_) => BlocProvider(
  //         create: (_) => PomodoroCubit()..startCustomTimer(totalMinutes),
  //         child: const FullscreenPomodoroPage(),
  //       ),
  //     ),
  //   );
  // }

  void _startSession() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FullscreenPomodoroPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final timeDisplay = "${_minutes.toString().padLeft(2, '0')} min";

    return Scaffold(
      appBar: AppBar(title: const Text("Start a Session")),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _showTimePickerBottomSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 40,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(
                    context,
                  ).colorScheme.secondary.withOpacity(0.1),
                ),
                child: Text(
                  "⏱ $timeDisplay",
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _startSession,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 14,
                ),
              ),
              child: const Text("Start Session"),
            ),
          ],
        ),
      ),
    );
  }
}
