import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/trips_screen.dart';
import 'state/trip_store.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => TripStore()..load(),
      child: const TripChecklistApp(),
    ),
  );
}

class TripChecklistApp extends StatelessWidget {
  const TripChecklistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Trip Checklist',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF8B5CF6),
          surface: Color(0xFF151520),
          onSurface: Color(0xFFF5F5F7),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0A0F),
          foregroundColor: Color(0xFFF5F5F7),
          elevation: 0,
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF8B5CF6);
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
        ),
        useMaterial3: true,
      ),
      home: const TripsScreen(),
    );
  }
}