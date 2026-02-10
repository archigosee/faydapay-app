import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const FaydaPayApp());
}

class FaydaPayApp extends StatelessWidget {
  const FaydaPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FaydaPay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A4A8E)),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
