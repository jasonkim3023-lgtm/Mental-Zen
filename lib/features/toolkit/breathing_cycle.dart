/// Box breathing: inhale 4s, hold 4s, exhale 4s, hold 4s.
/// Pure logic so it can be unit tested without timers.
enum BreathPhase { inhale, holdIn, exhale, holdOut }

extension BreathPhaseLabel on BreathPhase {
  String get label => switch (this) {
        BreathPhase.inhale => 'Breathe in',
        BreathPhase.holdIn => 'Hold',
        BreathPhase.exhale => 'Breathe out',
        BreathPhase.holdOut => 'Hold',
      };
}

class BreathingCycle {
  const BreathingCycle({this.phaseSeconds = 4});

  final int phaseSeconds;

  int get cycleSeconds => phaseSeconds * BreathPhase.values.length;

  /// Phase at [elapsedSeconds] since start.
  BreathPhase phaseAt(int elapsedSeconds) {
    final inCycle = elapsedSeconds % cycleSeconds;
    return BreathPhase.values[inCycle ~/ phaseSeconds];
  }

  /// Seconds left in the current phase (phaseSeconds … 1).
  int secondsLeftAt(int elapsedSeconds) => phaseSeconds - (elapsedSeconds % phaseSeconds);

  /// Completed full cycles.
  int cyclesDone(int elapsedSeconds) => elapsedSeconds ~/ cycleSeconds;

  /// Circle size from 0.0 (empty lungs) to 1.0 (full) for the animation.
  double fillAt(int elapsedSeconds) {
    final progress = (elapsedSeconds % phaseSeconds) / phaseSeconds;
    return switch (phaseAt(elapsedSeconds)) {
      BreathPhase.inhale => progress,
      BreathPhase.holdIn => 1.0,
      BreathPhase.exhale => 1.0 - progress,
      BreathPhase.holdOut => 0.0,
    };
  }
}

/// Steps for the 5-4-3-2-1 grounding exercise.
const List<String> kGroundingSteps = [
  'Name 5 things you can see.',
  'Name 4 things you can feel or touch.',
  'Name 3 things you can hear.',
  'Name 2 things you can smell.',
  'Name 1 thing you can taste, or one kind thing about yourself.',
];

const List<String> kGratitudePrompts = [
  'What is one small thing that went right today?',
  'Who is someone you are glad to have in your life, and why?',
  'What is something your body did for you today?',
  'What is a place that makes you feel calm?',
  'What is one thing you are looking forward to?',
];
