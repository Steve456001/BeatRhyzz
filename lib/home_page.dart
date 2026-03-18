import 'package:beatrhyz/drawer/account_information.dart';
import 'package:beatrhyz/drawer/app_preference.dart';
import 'package:beatrhyz/drawer/help_support.dart';
import 'package:beatrhyz/drawer/security_privacy.dart';
import 'package:beatrhyz/drawer/storage_management.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:beatrhyz/drawer/proflie.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Firebase auth instance for sign-out.
  final _firebaseAuth = FirebaseAuth.instance;
  // Google sign-in instance for clearing Google session.
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  TextStyle get _lexendStyle => GoogleFonts.lexend();

  void _openProfile() {
    debugPrint('👤 [HomePage] Opening profile page');
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfliePage()),
    );
  }

  // Logs user out from Google and Firebase.
  Future<void> _logout() async {
    try {
      // Sign out from Google session.
      await _googleSignIn.signOut();

      // Sign out from Firebase session.
      await _firebaseAuth.signOut();
      debugPrint('✅ [HomePage] User logged out successfully');

      // No extra local session is used in this app. If SharedPreferences or
      // secure storage is added later, clear it here as well.

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logged out successfully')));

      // No manual navigation is required. AuthGate (in main.dart) listens to
      // auth changes and automatically returns the app to LoginPage.
    } catch (error) {
      debugPrint('❌ [HomePage] Logout failed: $error');
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Home', style: _lexendStyle),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue),
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  'Menu',
                  style: GoogleFonts.lexend(color: Colors.white, fontSize: 24),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text('Profile', style: _lexendStyle),
              onTap: _openProfile,
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: Text('Account Information', style: _lexendStyle),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AccountInformationPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.tune_outlined),
              title: Text('App Preference', style: _lexendStyle),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AppPreferencePage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text('Security & Privacy', style: _lexendStyle),
              onTap: () {
               Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SecurityPrivacyPage()),
                );
              },
            ),
            // ListTile(
            //   leading: const Icon(Icons.settings_outlined),
            //   title: Text('Settings', style: _lexendStyle),
            //   onTap: () {
            //     Navigator.pop(context);
            //   },
            // ),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text('Help and Support', style: _lexendStyle),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HelpSupportPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.storage_outlined),
              title: Text('Storage Management', style: _lexendStyle),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StorageManagementPage()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text('Logout', style: _lexendStyle),
              onTap: () async {
                Navigator.pop(context);
                await _logout();
              },
            ),
          ],
        ),
      ),
      body: Center(
        child: Text('Welcome to the Home Page!', style: _lexendStyle),
      ),
    );
  }
}
