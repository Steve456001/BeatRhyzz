import 'package:beatrhyz/features/smtp/presentation/screens/otp_page.dart';
import 'package:beatrhyz/features/smtp/presentation/screens/smtp.dart';
import 'package:beatrhyz/features/chat/services/beatrhyz_id_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:beatrhyz/features/auth/presentation/screens/create_account.dart';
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
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  final _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _userInfoService = SupabaseUserInfoService();

  bool _isPasswordVisible = false;
  bool _isGoogleLoading = false;
  bool _isEmailLoading = false;
  bool _isOtpLoading = false;

  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);

  Future<void> _saveUserData({
    required firebase_auth.User user,
    required String method,
  }) async {
    debugPrint('💾 [LoginPage] Saving login data for ${user.uid} via $method');
    await _firestore.collection('Sign in').doc(user.uid).set({
      'uid': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'displayName': user.displayName ?? '',
      'method': method,
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await BeatrhyzIdService.ensureUserDoc(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'BeatRhyz User',
    );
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

  // ── Google Sign In ──
  Future<void> _handleGoogleSignIn() async {
    debugPrint('🔵 [LoginPage] Google sign-in started');
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);
    try {
      final account = await _googleSignIn.signIn();
      if (!mounted) return;
      if (account == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google sign-in canceled.')),
        );
      } else {
        final googleAuth = await account.authentication;
        if (googleAuth.idToken == null || googleAuth.accessToken == null) {
          throw firebase_auth.FirebaseAuthException(
            code: 'missing-google-token',
            message: 'Google token is missing. Please try again.',
          );
        }
        final credential = firebase_auth.GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
          accessToken: googleAuth.accessToken,
        );

        final uc = await _firebaseAuth.signInWithCredential(credential);
        final user = uc.user;
        if (user != null) await _saveUserData(user: user, method: 'google');
        if (!mounted) return;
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
      if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-in failed: $error')));
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  // ── Email Sign In ──
  Future<void> _handleEmailSignIn() async {
    debugPrint('📧 [LoginPage] Email sign-in started');
    if (_isEmailLoading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password.')),
      );
      return;
    }
    setState(() => _isEmailLoading = true);
    try {
      final uc = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = uc.user;
      if (user != null) await _saveUserData(user: user, method: 'email');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Signed in successfully')));
    } on firebase_auth.FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Email sign-in failed.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Email sign-in failed: $error')));
    } finally {
      if (mounted) setState(() => _isEmailLoading = false);
    }
  }

  // ── Send OTP ──
  Future<void> _handleSendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Email enter pannunga!')));
      return;
    }
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valid email enter pannunga!')),
      );
      return;
    }

    setState(() => _isOtpLoading = true);

    final otp = SmtpService.generateOtp();
    final success = await SmtpService.sendOtp(to: email, otp: otp);

    setState(() => _isOtpLoading = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OTP sent! Check your email 📧'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpPage(email: email, otp: otp),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'OTP delivery not confirmed. Check email spam/junk and try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 30),

                  // ── Logo ──
                  Center(
                    child: _neuBox(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(16),
                      child: Image.asset(
                        'android/assets/logoss.png',
                        height: 90,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Headline ──
                  Text(
                    "Welcome back\nyou've been missed!",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: const Color(0xFF2C2C3E),
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Email Field ──
                  _neuInputField(
                    controller: _emailController,
                    hintText: 'Email Address',
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 14),

                  // ── Password Field ──
                  _neuInputField(
                    controller: _passwordController,
                    hintText: 'Password',
                    obscureText: !_isPasswordVisible,
                    suffix: GestureDetector(
                      onTap: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible,
                      ),
                      child: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: const Color(0xFF9898A8),
                        size: 20,
                      ),
                    ),
                  ),

                  // ── Forgot Password ──
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.only(top: 8, bottom: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        overlayColor: Colors.transparent,
                      ),
                      child: Text(
                        'Forgot Password?',
                        style: GoogleFonts.lexend(
                          color: const Color(0xFF9898A8),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Sign In Button ──
                  _neuButton(
                    onTap: _isEmailLoading ? null : _handleEmailSignIn,
                    child: _isEmailLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                        : Text(
                            'Sign In',
                            style: GoogleFonts.lexend(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),

                  const SizedBox(height: 12),

                  // ── Send OTP Button ──
                  _neuButtonOutline(
                    onTap: _isOtpLoading ? null : _handleSendOtp,
                    child: _isOtpLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Color(0xFF1C1C2E),
                              strokeWidth: 2.2,
                            ),
                          )
                        : Text(
                            'Send OTP',
                            style: GoogleFonts.lexend(
                              color: const Color(0xFF1C1C2E),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),

                  const SizedBox(height: 24),

                  // ── OR Divider ──
                  Row(
                    children: [
                      const Expanded(child: Divider(color: Color(0xFFD0D0DA))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          'Or continue with',
                          style: GoogleFonts.lexend(
                            color: const Color(0xFF9898A8),
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: Color(0xFFD0D0DA))),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Social Buttons ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Google
                      _neuSocialSquare(
                        onTap: _isGoogleLoading ? null : _handleGoogleSignIn,
                        child: _isGoogleLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF2C2C3E),
                                ),
                              )
                            : ClipOval(
                                child: Image.network(
                                  'https://developers.google.com/identity/images/g-logo.png',
                                  width: 30,
                                  height: 30,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),

                      const SizedBox(width: 20),

                      // Facebook
                      _neuSocialSquare(
                        onTap: () {},
                        child: Container(
                          width: 33,
                          height: 33,
                          decoration: const BoxDecoration(
                            color: Color(0xFF1877F2),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Text(
                              'f',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 34),

                  // ── Not a member? ──
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CreateAccountPage(),
                      ),
                    ),
                    child: Center(
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.lexend(
                            fontSize: 14,
                            color: const Color(0xFF9898A8),
                            fontWeight: FontWeight.w400,
                          ),
                          children: [
                            const TextSpan(text: 'Not a member?  '),
                            TextSpan(
                              text: 'Register now',
                              style: GoogleFonts.lexend(
                                color: const Color(0xFF007AFF),
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Neumorphic container ──
  Widget _neuBox({
    required Widget child,
    double borderRadius = 16,
    EdgeInsets padding = const EdgeInsets.all(0),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.85),
            blurRadius: 12,
            offset: const Offset(-4, -4),
          ),
          BoxShadow(
            color: const Color(0xFFA8A8B8).withOpacity(0.45),
            blurRadius: 12,
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  // ── Neumorphic Input Field ──
  Widget _neuInputField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.90),
            blurRadius: 10,
            offset: const Offset(-4, -4),
          ),
          BoxShadow(
            color: const Color(0xFFA8A8B8).withOpacity(0.40),
            blurRadius: 10,
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        style: GoogleFonts.lexend(
          color: const Color(0xFF2C2C3E),
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 16,
          ),
          filled: true,
          fillColor: _surface,
          hintText: hintText,
          hintStyle: GoogleFonts.lexend(
            color: const Color(0xFFAAAAAB),
            fontSize: 14,
            fontWeight: FontWeight.w300,
          ),
          suffixIcon: suffix != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: suffix,
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.5),
          ),
        ),
      ),
    );
  }

  // ── Neumorphic Filled Button ──
  Widget _neuButton({required Widget child, required VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C2E),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(-3, -3),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.40),
              blurRadius: 14,
              offset: const Offset(4, 6),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }

  // ── Neumorphic Outline Button (Send OTP) ──
  Widget _neuButtonOutline({
    required Widget child,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1C1C2E), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.90),
              blurRadius: 8,
              offset: const Offset(-3, -3),
            ),
            BoxShadow(
              color: const Color(0xFFA8A8B8).withOpacity(0.40),
              blurRadius: 8,
              offset: const Offset(3, 3),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }

  // ── Social Button ──
  Widget _neuSocialSquare({
    required Widget child,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 65,
        height: 65,
        decoration: BoxDecoration(
          color: const Color(0xFFEEEEF4),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.95),
              blurRadius: 10,
              offset: const Offset(-4, -4),
            ),
            BoxShadow(
              color: const Color(0xFFB0B0C4).withOpacity(0.55),
              blurRadius: 10,
              offset: const Offset(4, 4),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
