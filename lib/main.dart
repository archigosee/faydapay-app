import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const FaydaPayApp());
}

class FaydaPayApp extends StatelessWidget {
  const FaydaPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kDemoMode ? 'FaydaPay (Demo)' : 'FaydaPay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A4A8E)),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      // Visible "DEMO" ribbon on every screen in demo mode.
      builder: (context, child) => kDemoMode
          ? Banner(
              message: 'DEMO',
              location: BannerLocation.topEnd,
              color: const Color(0xFFE67E22),
              child: child ?? const SizedBox.shrink(),
            )
          : child ?? const SizedBox.shrink(),
      home: const LoginScreen(),
    );
  }
}
