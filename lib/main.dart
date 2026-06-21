import 'package:flutter/material.dart';

import 'screens/main_scaffold.dart';

void main() {
  runApp(const CalorieSnapApp());
}

class CalorieSnapApp extends StatelessWidget {
  const CalorieSnapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '칼로리 스냅',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: const MainScaffold(),
    );
  }
}
