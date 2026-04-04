import 'package:flutter/material.dart';
import 'package:flutter_onboarding_screen_adaptive/pages/onboarding_screen.dart';
import 'package:forcen_noteapp/auth/login.dart';
import 'package:forcen_noteapp/config/supabase_config.dart';
import 'package:forcen_noteapp/home.dart';
import 'package:forcen_noteapp/profile.dart';
import 'package:forcen_noteapp/task_form.dart';
import 'package:forcen_noteapp/onboarding/screen_one.dart';
import 'package:forcen_noteapp/onboarding/screen_three.dart';
import 'package:forcen_noteapp/onboarding/screen_two.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: "env");
  SupabaseConfig.validate();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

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
      routes: {
        "/home": (context) => const Home(),
        "/login": (context) => const LoginScreen(),
        "/profile": (context) => const ProfilePage(),
        "/task-form": (context) => const TaskFormPage(),
      },
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;
        if (session != null) {
          return const Home();
        }

        return OnboardingScreen(
          pages: const [ScreenOne(), ScreenTwo(), ScreenThree()],
          onSkipSelected: () =>
              Navigator.pushReplacementNamed(context, "/login"),
          onGetStarted: () => Navigator.pushReplacementNamed(context, "/login"),
          skipText: "Passer",
        );
      },
    );
  }
}
