// lib/main.dart
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(UberChefApp());
}

class UberChefApp extends StatelessWidget {
  const UberChefApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UberChef',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: SplashScreen(),
    );
  }
}
