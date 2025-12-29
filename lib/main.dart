import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/coin_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => CoinProvider(),
      child: const CryptoTrackerApp(),
    ),
  );
}

class CryptoTrackerApp extends StatelessWidget {
  const CryptoTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0E11),
      ),
      home: const HomeScreen(),
    );
  }
}
