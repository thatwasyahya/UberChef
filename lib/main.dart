import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:frontend/screens/auth_screen.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseDatabase.instance.databaseURL = "https://uberchef-b77fe-default-rtdb.firebaseio.com/";

  // Option 2: Utiliser le fournisseur de débogage avec debugToken spécifique
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
  );

  runApp(const UberChefApp());
}

class UberChefApp extends StatelessWidget {
  const UberChefApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UberChef',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [routeObserver],
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => AuthScreen(),
        // Ajoutez votre page de login ici
        '/signup': (context) => AuthScreen(),
        // Ajoutez votre page de signup ici'
      },
    );
  }
}
