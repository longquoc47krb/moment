import 'package:flutter/material.dart';

/// Gradient backgrounds selectable for countdown events (stored by index).
const countdownGradients = <LinearGradient>[
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8C72D9), Color(0xFF536BE5), Color(0xFF39BFD1)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8FE0C8), Color(0xFF5BB8A0)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF7A0A8), Color(0xFFF07883)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF8CF8B), Color(0xFFF3B75F)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC3B6FA), Color(0xFFA99AF4)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8CCBEF), Color(0xFF4F9FD6)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4A5675), Color(0xFF20283A)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF9A8D4), Color(0xFFA99AF4)],
  ),
  // Aurora palettes (appended, so saved indices stay valid).
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4FE3B0), Color(0xFF16A571), Color(0xFF39BFD1)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8C72D9), Color(0xFF493B9E)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF536BE5), Color(0xFF39BFD1)],
  ),
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF493B9E), Color(0xFF11152B)],
  ),
];

LinearGradient gradientAt(int index) =>
    countdownGradients[index.clamp(0, countdownGradients.length - 1)];

/// Preset "remind me before" choices, in minutes.
const advancePresets = <int>[5, 10, 15, 30, 60, 1440];
