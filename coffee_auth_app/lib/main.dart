import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Supabase.initialize(
    url: 'https://wommznrpkqkkcmbhzciv.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndvbW16bnJwa3Fra2NtYmh6Y2l2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQxNzMyMDYsImV4cCI6MjA3OTc0OTIwNn0.i7n5PjLBlJZ5VZfjh_5QHz6F7TGzHJ9pAZBzUkAXri0',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
      useMaterial3: true,
    );

    final textTheme = GoogleFonts.dmSansTextTheme(base.textTheme);

    final appBarTitleStyle = GoogleFonts.playfairDisplay(
      textStyle: textTheme.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );

    return MaterialApp(
      title: 'Coffee Auth App',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        textTheme: textTheme,
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: Colors.brown[400],
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          shape: null,
          titleTextStyle: appBarTitleStyle,
        ),
        bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
          backgroundColor: const Color(0xFFFFF8F0),
          selectedItemColor: Colors.brown[400],
          unselectedItemColor: Colors.brown[200],
          selectedLabelStyle: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
