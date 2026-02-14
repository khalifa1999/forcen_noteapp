import 'package:flutter/material.dart';
import 'package:forcen_noteapp/home.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: Colors.blue,
          onPrimary: Colors.black,
          secondary: Colors.grey,
          onSecondary: Colors.grey,
          error: Colors.grey,
          onError: Colors.grey,
          surface: Colors.white,
          onSurface: Colors.black,
        ),
      ),
      home: const Home(),
    );
  }
}
