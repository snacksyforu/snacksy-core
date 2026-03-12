import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'auth_wrapper.dart'; // The new router

// Global ValueNotifier to handle Dark/Light mode toggle across the app
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase using the provided Web keys
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAyJJUP169sYdivJutY11s2_cAZAENW3yU",
      authDomain: "snacksy-f4371.firebaseapp.com",
      projectId: "snacksy-f4371",
      storageBucket: "snacksy-f4371.firebasestorage.app",
      messagingSenderId: "992937439538",
      appId: "1:992937439538:web:9cf04c64a0c3c6d3e6672b",
      measurementId: "G-BKK2W4LXB7",
    ),
  );

  runApp(const SnacksyApp());
}

class SnacksyApp extends StatelessWidget {
  const SnacksyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          title: 'Snacksy',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFFF8C00), // Orange
              primary: const Color(0xFFFF8C00),
              secondary: const Color(0xFFFF4B2B), // Red
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            textTheme: GoogleFonts.poppinsTextTheme(
              ThemeData.light().textTheme,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              brightness: Brightness.dark,
              seedColor: const Color(0xFFFF8C00),
              primary: const Color(0xFFFF8C00),
              secondary: const Color(0xFFFF4B2B),
              surface: const Color(0xFF121212),
              onSurface: Colors.white,
            ),
            textTheme: GoogleFonts.poppinsTextTheme(
              ThemeData.dark().textTheme,
            ),
            useMaterial3: true,
          ),
          home: AuthWrapper(), // Triggers dynamic routing
        );
      },
    );
  }
}
