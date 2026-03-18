import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:beatrhyz/auth/create_account.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers for user credentials.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  final _firebaseAuth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  // Service to sync Firebase user data into Supabase user_info table.
  final _userInfoService = SupabaseUserInfoService();

  bool _isPasswordVisible = false;
  bool _isGoogleLoading = false;
  bool _isEmailLoading = false;

  Future<void> _saveUserData({
    required User user,
    required String method,
  }) async {
    debugPrint('💾 [LoginPage] Saving login data for ${user.uid} via $method');
    // Save (or update) user profile in Firestore like your sample code.
    await _firestore.collection('Sign in').doc(user.uid).set({
      'uid': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'method': method,
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Sync Firebase user details into Supabase user_info table.
    // ensureCurrentUserRowExists() will create row if not exists, else skip.
    await _userInfoService.ensureCurrentUserRowExists(
  displayName: user.displayName ?? '',
  email: user.email ?? '',
);
    debugPrint('✅ [LoginPage] User data saved for ${user.uid}');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    debugPrint('🔵 [LoginPage] Google sign-in started');
    if (_isGoogleLoading) {
      return;
    }

    setState(() {
      _isGoogleLoading = true;
    });

    try {
      // Opens Google account picker and lets the user choose an account.
      final account = await _googleSignIn.signIn();
      if (!mounted) {
        return;
      }

      if (account == null) {
        debugPrint('⚠️ [LoginPage] Google sign-in cancelled');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google sign-in canceled.')),
        );
      } else {
        // Gets Google OAuth tokens needed to create Firebase credentials.
        final googleAuth = await account.authentication;

        if (googleAuth.idToken == null || googleAuth.accessToken == null) {
          throw FirebaseAuthException(
            code: 'missing-google-token',
            message: 'Google token is missing. Please try again.',
          );
        }

        // Converts Google tokens into a Firebase credential.
        final credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
          accessToken: googleAuth.accessToken,
        );

        // Signs the user into Firebase Auth using that credential.
        final userCredential = await _firebaseAuth.signInWithCredential(
          credential,
        );

        // Reads Firebase user info for success feedback.
        final user = userCredential.user;

        if (user != null) {
          await _saveUserData(user: user, method: 'google');
        }
        debugPrint(
          '✅ [LoginPage] Google sign-in success: ${user?.email ?? account.email}',
        );

        if (!mounted) {
          return;
        }

        // No manual navigation needed here: AuthGate listens to Firebase auth
        // state and automatically routes authenticated users to HomePage.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Signed in as ${user?.email ?? account.email}'),
          ),
        );
      }
    } on PlatformException catch (error) {
      final details = (error.message ?? error.details?.toString() ?? '')
          .toLowerCase();
      final isApi10 =
          details.contains('apiexception: 10') ||
          details.contains('status code 10') ||
          details.contains('developer_error');

      debugPrint('❌ [LoginPage] Google sign-in platform error: $error');
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isApi10
                ? 'Google Sign-In config mismatch (SHA/package). Please update Firebase Android SHA-1 and re-download google-services.json.'
                : 'Google sign-in failed: ${error.message ?? error.code}',
          ),
        ),
      );
    } catch (error) {
      debugPrint('❌ [LoginPage] Google sign-in failed: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-in failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
        });
      }
    }
  }

  Future<void> _handleEmailSignIn() async {
    debugPrint('📧 [LoginPage] Email sign-in started');
    if (_isEmailLoading) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password.')),
      );
      return;
    }

    setState(() {
      _isEmailLoading = true;
    });

    try {
      // Signs in user with Firebase Email/Password provider.
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        await _saveUserData(user: user, method: 'email');
      }
      debugPrint('✅ [LoginPage] Email sign-in success: $email');

      if (!mounted) {
        return;
      }

      // AuthGate in main.dart will automatically show HomePage.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Signed in successfully')));
    } on FirebaseAuthException catch (error) {
      debugPrint('❌ [LoginPage] Email sign-in Firebase error: ${error.code}');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Email sign-in failed.')),
      );
    } catch (error) {
      debugPrint('❌ [LoginPage] Email sign-in failed: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Email sign-in failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isEmailLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05050D),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Image.asset(
                      'android/assets/logoss.png',
                      height: 170,
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text(
                    'Welcome back',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sign in to continue',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _inputField(
                    controller: _emailController,
                    hintText: 'Email Address',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 10),
                  _inputField(
                    controller: _passwordController,
                    hintText: 'Password',
                    icon: Icons.lock_outline,
                    obscureText: !_isPasswordVisible,
                    trailing: IconButton(
                      onPressed: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 44,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3AC9FF), Color(0xFF5F2EFF)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ElevatedButton(
                        onPressed: _isEmailLoading ? null : _handleEmailSignIn,
                        style: ElevatedButton.styleFrom(
                          shadowColor: Colors.transparent,
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          _isEmailLoading ? 'SIGNING IN...' : 'SIGN IN',
                          style: GoogleFonts.lexend(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          color: Colors.cyanAccent.withValues(alpha: 0.6),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OR',
                          style: GoogleFonts.lexend(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          color: Colors.cyanAccent.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _socialButton(
                    leading: ClipOval(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: Image.network(
                          'https://developers.google.com/identity/images/g-logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    text: _isGoogleLoading
                        ? 'Signing in with Google...'
                        : 'Continue with Google',
                    onTap: _isGoogleLoading ? null : _handleGoogleSignIn,
                  ),
                  const SizedBox(height: 10),
                  _socialButton(
                    leading: Transform.translate(
                      offset: const Offset(14, 0),
                      child: ClipOval(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: Image.network(
                            'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b9/2023_Facebook_icon.svg/1024px-2023_Facebook_icon.svg.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    text: '   Continue with Facebook',
                    onTap: () {},
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {},
                    style:
                        TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ).copyWith(
                          overlayColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                          splashFactory: NoSplash.splashFactory,
                        ),
                    child: Text(
                      'Forget Password?',
                      style: GoogleFonts.lexend(
                        color: const Color(0xFF3A8BFF),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CreateAccountPage(),
                        ),
                      );
                    },
                    style:
                        TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ).copyWith(
                          overlayColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                          splashFactory: NoSplash.splashFactory,
                        ),
                    child: Text(
                      'Create Account',
                      style: GoogleFonts.lexend(
                        color: const Color(0xFFA540FF),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? trailing,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.lexend(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        filled: true,
        fillColor: const Color(0xFF0A0A1A),
        hintText: hintText,
        hintStyle: GoogleFonts.lexend(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.65)),
        suffixIcon: trailing,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4F78FF)),
        ),
      ),
    );
  }

  Widget _socialButton({
    IconData? icon,
    Widget? leading,
    Color iconColor = Colors.white,
    required String text,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
          backgroundColor: const Color(0xFF070712),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: leading ?? Icon(icon ?? Icons.circle, color: iconColor, size: 24),
        label: Text(
          text,
          style: GoogleFonts.lexend(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}