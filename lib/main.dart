import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:movie/controllers/movie_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://uoqbautqxmwiiyhujecf.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVvcWJhdXRxeG13aWl5aHVqZWNmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDY2MTE3NjAsImV4cCI6MjA2MjE4Nzc2MH0.arwpS4NgrDeuK2SW-maIeQ6rEulFhL5OqcXBJMpNYbQ',
  );

  Get.put(MovieController());
  runApp(
      MovieApp()
  );
}

class MovieApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ứng dụng xem phim',
      theme: ThemeData(
        primarySwatch: Colors.red,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        // Thiết lập chủ đề tối cho ứng dụng phim
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Color(0xFF0F0F0F),
        appBarTheme: AppBarTheme(
          backgroundColor: Color(0xFF1A1A1A),
          elevation: 0,
        ),
      ),
      home: HomeScreen(),
    );
  }
}