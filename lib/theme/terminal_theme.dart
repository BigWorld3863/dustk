import 'package:flutter/material.dart';

import '../models/air_grade.dart';

const terminalGreen = Color(0xFF7CFF5B);
const terminalDim = Color(0xFF4EA83F);
const terminalFaint = Color(0xFF245C25);
const terminalBlack = Color(0xFF030804);
const terminalAmber = Color(0xFFFFD36D);
const terminalBlue = Color(0xFF57C7FF);
const terminalOrange = Color(0xFFFF9B42);
const terminalRed = Color(0xFFFF4A3D);
const terminalSilver = Color(0xFFD5DDD2);

Color colorForAirGrade(AirGrade grade) => switch (grade) {
  AirGrade.clear => terminalBlue,
  AirGrade.normal => terminalGreen,
  AirGrade.bad => terminalOrange,
  AirGrade.critical => terminalRed,
  AirGrade.sensorError => terminalSilver,
};

Color dimForTerminalColor(Color color) {
  return Color.lerp(terminalBlack, color, 0.62)!;
}

Color faintForTerminalColor(Color color) {
  return Color.lerp(terminalBlack, color, 0.34)!;
}

ThemeData buildTerminalTheme() {
  const terminalText = TextTheme(
    bodySmall: TextStyle(fontFamily: 'monospace'),
    bodyMedium: TextStyle(fontFamily: 'monospace'),
    bodyLarge: TextStyle(fontFamily: 'monospace'),
    labelSmall: TextStyle(fontFamily: 'monospace'),
    labelMedium: TextStyle(fontFamily: 'monospace'),
    labelLarge: TextStyle(fontFamily: 'monospace'),
    titleSmall: TextStyle(fontFamily: 'monospace'),
    titleMedium: TextStyle(fontFamily: 'monospace'),
    titleLarge: TextStyle(fontFamily: 'monospace'),
    headlineSmall: TextStyle(fontFamily: 'monospace'),
    headlineMedium: TextStyle(fontFamily: 'monospace'),
    headlineLarge: TextStyle(fontFamily: 'monospace'),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.black,
    fontFamily: 'monospace',
    textTheme: terminalText.apply(
      bodyColor: terminalGreen,
      displayColor: terminalGreen,
    ),
    colorScheme: const ColorScheme.dark(
      primary: terminalGreen,
      surface: terminalBlack,
    ),
  );
}
