import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'clock.dart';

/// Emits the current time every minute (list cards, dashboard).
/// Auto-disposed with the last listener so no timer outlives the screen.
final minuteTickProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  final now = ref.watch(clockProvider);
  yield now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => now());
});

/// Emits the current time every second. Only watched by the countdown detail
/// screen while it is visible (no background second-by-second work).
final secondTickProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  final now = ref.watch(clockProvider);
  yield now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => now());
});
