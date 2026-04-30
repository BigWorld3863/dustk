import 'package:flutter/material.dart';

import '../screens/boot_sequence_screen.dart';
import '../theme/terminal_theme.dart';

class DustkApp extends StatelessWidget {
  const DustkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'dustk',
      debugShowCheckedModeBanner: false,
      theme: buildTerminalTheme(),
      home: const BootSequenceScreen(),
    );
  }
}
