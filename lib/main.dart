import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:beatrhyz/auth/login_page.dart';
import 'package:beatrhyz/home_page.dart';
// ── audio_handler import removed — AudioPlayer managed directly in HomePage ──

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('🚀 [main] App bootstrap started');

  // ── Load .env first ──
  await dotenv.load(fileName: ".env");
  debugPrint('✅ [main] .env loaded');

  // ── Firebase init ──
  await Firebase.initializeApp();
  debugPrint('✅ [main] Firebase initialized');

  // ── Get Supabase credentials from .env ──
  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'];

  // ── Crash immediately if missing — better than silent failure ──
  if (supabaseUrl == null || supabaseKey == null) {
    throw Exception("❌ Missing SUPABASE credentials in .env");
  }

  await Supabase.initialize(
    url    : supabaseUrl,
    anonKey: supabaseKey,
  );
  debugPrint('✅ [main] Supabase initialized');

  // ── initAudioService() removed — no audio_service package needed ──
  // AudioPlayer + audio_session handles background play directly

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title                     : 'BeatRhyz',
      debugShowCheckedModeBanner: false,
      // ── Light theme — neumorphic UI needs light background ──
      theme: ThemeData(
        useMaterial3           : true,
        brightness             : Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFE8E8EE),
        colorScheme            : ColorScheme.fromSeed(
          seedColor : const Color(0xFF6060A0),
          brightness: Brightness.light,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<firebase_auth.User?>(
      stream     : firebase_auth.FirebaseAuth.instance.authStateChanges(),
      initialData: firebase_auth.FirebaseAuth.instance.currentUser,
      builder    : (context, snapshot) {

        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint('⏳ [AuthGate] Waiting for auth state...');
          return const Scaffold(
            backgroundColor: Color(0xFFE8E8EE),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF6060A0)),
            ),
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