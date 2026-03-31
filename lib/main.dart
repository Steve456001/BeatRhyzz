import 'dart:async';
import 'dart:ui';
import 'package:beatrhyz/core/errors/global_error_handler.dart';
import 'package:beatrhyz/core/theme/dark_theme.dart';
import 'package:beatrhyz/core/theme/theme_provider.dart';
import 'package:beatrhyz/core/utils/snackbar_service.dart';
import 'package:beatrhyz/features/auth/presentation/providers/auth_provider.dart';
import 'package:beatrhyz/features/auth/presentation/screens/login_page.dart';
import 'package:beatrhyz/features/vocie_call/call_service.dart';
import 'package:beatrhyz/features/vocie_call/incoming_call_handler.dart';
import 'package:beatrhyz/home_page.dart';
import 'package:beatrhyz/notification_service.dart';
import 'package:beatrhyz/online_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  FlutterError.onError = GlobalErrorHandler.handleFlutterError;

  PlatformDispatcher.instance.onError = (error, stack) {
    GlobalErrorHandler.handleZoneError(error, stack);
    return true;
  };

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    await dotenv.load(fileName: ".env");
    await Firebase.initializeApp();
    await NotificationService.initialize();

    final supabaseUrl = dotenv.env['SUPABASE_URL']!;
    final supabaseKey = dotenv.env['SUPABASE_ANON_KEY']!;
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);

    runApp(const ProviderScope(child: MyApp()));
  }, GlobalErrorHandler.handleZoneError);
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  StreamSubscription<String>? _tokenRefreshSub;
  bool _callHandlerInitialized = false; // ✅ Guard

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    OnlineService.setOnline();

    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null && !_callHandlerInitialized) {
        _callHandlerInitialized = true; // ✅ Once only
        CallService.connectSocket(user.uid);

        Future.delayed(const Duration(milliseconds: 500), () {
          IncomingCallHandler.listen(ref);
        });
      }

      // Logout aana reset pannu
      if (user == null) {
        _callHandlerInitialized = false;
      }
    });

    _tokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      OnlineService.setOnline();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      OnlineService.setOffline();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tokenRefreshSub?.cancel();
    OnlineService.setOffline();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeProvider);
    return MaterialApp(
      title: 'BeatRhyz',
      debugShowCheckedModeBanner: false,
      navigatorKey: IncomingCallHandler.navigatorKey, // ✅
      scaffoldMessengerKey: SnackBarService.messengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider);
    final bg = isDark ? const Color(0xFF12121A) : const Color(0xFFE8E8EE);
    final accent =
        isDark ? const Color(0xFF9090D0) : const Color(0xFF6060A0);
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) =>
          user != null ? const HomePage() : const LoginPage(),
      loading: () => Scaffold(
        backgroundColor: bg,
        body:
            Center(child: CircularProgressIndicator(color: accent)),
      ),
      error: (_, __) => Scaffold(
        backgroundColor: bg,
        body: Center(
          child:
              Text('Auth error', style: TextStyle(color: accent)),
        ),
      ),
    );
  }
}
