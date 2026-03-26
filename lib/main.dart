import 'package:beatrhyz/core/dark_theme.dart';
import 'package:beatrhyz/core/theme_provider.dart';
import 'package:beatrhyz/features/music_provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:beatrhyz/auth/login_page.dart';
import 'package:beatrhyz/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('🚀 [main] App bootstrap started');

  await dotenv.load(fileName: ".env");
  debugPrint('✅ [main] .env loaded');

  await Firebase.initializeApp();
  debugPrint('✅ [main] Firebase initialized');

  final supabaseUrl = dotenv.env['SUPABASE_URL'];
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'];

  if (supabaseUrl == null || supabaseKey == null) {
    throw Exception("❌ Missing SUPABASE credentials in .env");
  }

  await Supabase.initialize(
    url    : supabaseUrl,
    anonKey: supabaseKey,
  );
  debugPrint('✅ [main] Supabase initialized');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => FavouritesProvider()),
        ChangeNotifierProvider(create: (_) => RecentlyPlayedProvider()),
        ChangeNotifierProvider(create: (_) => PlaylistsProvider()),
        ChangeNotifierProvider(create: (_) => DownloadsProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    return MaterialApp(
      title                     : 'BeatRhyz',
      debugShowCheckedModeBanner: false,
      theme                     : AppTheme.light,
      darkTheme                 : AppTheme.dark,
      themeMode                 : isDark ? ThemeMode.dark : ThemeMode.light,
      home                      : const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final bg     = isDark ? const Color(0xFF12121A) : const Color(0xFFE8E8EE);
    final accent = isDark ? const Color(0xFF9090D0) : const Color(0xFF6060A0);

    return StreamBuilder<firebase_auth.User?>(
      stream: firebase_auth.FirebaseAuth.instance.authStateChanges(),
      // initialData illama vaikkirom — stream-e decide pannatum
      // (logout aana immediately LoginPage-ku jump aagum)
      builder: (context, snapshot) {

        // Stream connect aagum varai loading kaatrom
        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint('⏳ [AuthGate] Waiting for auth state...');
          return Scaffold(
            backgroundColor: bg,
            body: Center(
              child: CircularProgressIndicator(color: accent),
            ),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          debugPrint('✅ [AuthGate] User session found -> HomePage');
          return const HomePage();
        }

        debugPrint('🔐 [AuthGate] No session -> LoginPage');
        return const LoginPage();
      },
    );
  }
}