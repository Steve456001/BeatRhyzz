import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:beatrhyz/auth/login_page.dart';
import 'package:beatrhyz/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('🚀 [main] App bootstrap started');

  // 🔥 LOAD .env FIRST
  await dotenv.load(fileName: ".env");
  debugPrint('✅ [main] .env loaded');

  // Firebase init
  await Firebase.initializeApp();
  debugPrint('✅ [main] Firebase initialized');

  // 🔥 GET VALUES FROM .env
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'];

  // ❌ If null → crash immediately (better than silent failure)
  if (supabaseUrl == null || supabaseKey == null) {
    throw Exception("❌ Missing SUPABASE credentials in .env");
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseKey,
  );
  debugPrint('✅ [main] Supabase initialized');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BeatRhyz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<firebase_auth.User?>(
      stream: firebase_auth.FirebaseAuth.instance.authStateChanges(),
      initialData: firebase_auth.FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {

        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint('⏳ [AuthGate] Waiting for auth state...');
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data != null) {
          debugPrint('✅ [AuthGate] User session found -> HomePage');
          return const HomePage();
        }

        debugPrint('🔐 [AuthGate] No session -> LoginPage');
        return const LoginPage();
      },
    );
  }
}