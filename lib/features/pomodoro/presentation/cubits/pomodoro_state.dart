class PomodoroState {
  final int remaining;
  final int totalDuration;
  final bool isRunning;
  final int earnedCoins;

  PomodoroState({
    required this.remaining,
    required this.totalDuration,
    required this.isRunning,
    this.earnedCoins = 0,
  });

  factory PomodoroState.initial() {
    return PomodoroState(
      remaining: 1500,
      totalDuration: 1500,
      isRunning: false,
      earnedCoins: 0,
    );
  }

  PomodoroState copyWith({
    int? remaining,
    int? totalDuration,
    bool? isRunning,
    int? earnedCoins,
  }) {
    return PomodoroState(
      remaining: remaining ?? this.remaining,
      totalDuration: totalDuration ?? this.totalDuration,
      isRunning: isRunning ?? this.isRunning,
      earnedCoins: earnedCoins ?? this.earnedCoins,
    );
  }
}
