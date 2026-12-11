import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Source of "now". Overridden in tests for deterministic output.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
