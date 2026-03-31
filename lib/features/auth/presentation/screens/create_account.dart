import 'package:beatrhyz/features/auth/presentation/screens/login_page.dart';
import 'package:beatrhyz/features/chat/services/beatrhyz_id_service.dart';
import 'package:beatrhyz/home_page.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';

class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  final _userInfoService = SupabaseUserInfoService();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isCreating = false;
  bool _isGoogleLoading = false;

  // ── Palette (same as LoginPage) ──
  static const Color _bg = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);

  Future<void> _saveUserData({
    required firebase_auth.User user,
    required String displayName,
    required String email,
    required String method,
    required String password,
  }) async {
    debugPrint(
      '💾 [CreateAccountPage] Saving user data for ${user.uid} via $method',
    );
    await _firestore.collection('Sign up').doc(user.uid).set({
      'uid': user.uid,
      'email': email,
      'name': displayName,
      'displayName': displayName,
      'method': method,
      'password': password,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await BeatrhyzIdService.ensureUserDoc(
      uid: user.uid,
      email: email,
      displayName: displayName,
    );
    await _userInfoService.ensureCurrentUserRowExists(
      displayName: displayName,
      email: email,
    );
    debugPrint(
      '✅ [CreateAccountPage] Supabase user_info sync done for ${user.uid}',
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createAccountWithEmail() async {
    if (_isCreating) return;
    final displayName = _displayNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (displayName.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Display Name, Email, Password required.'),
        ),
      );
      return;
    }
    if (password != confirmPassword) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match.')));
      return;
    }

    setState(() => _isCreating = true);
    try {
      final uc = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await uc.user?.updateDisplayName(displayName);
      await _saveUserData(
        user: uc.user!,
        displayName: displayName,
        email: email,
        method: 'email',
        password: password,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Account creation failed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Account creation failed: $e')));
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _signUpWithGoogle() async {
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);
    try {
      final account = await _googleSignIn.signIn();
      if (!mounted) return;
      if (account == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google sign-up canceled.')),
        );
        return;
      }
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
      if (user != null) {
        await _saveUserData(
          user: user,
          method: 'google',
          displayName: user.displayName?.trim().isNotEmpty == true
              ? user.displayName!.trim()
              : 'BeatRhyz User',
          email: user.email ?? '',
          password: '',
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Google sign-up failed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-up failed: $e')));
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  void _goToLogin() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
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
                  const SizedBox(height: 20),

                  // ── Logo ──
                  Center(
                    child: _neuBox(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(16),
                      child: Image.asset(
                        'android/assets/logoss.png',
                        height: 80,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ── Headline ──
                  Text(
                    'Get Started',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: const Color(0xFF2C2C3E),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create your account',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: const Color(0xFF9898A8),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Display Name ──
                  _neuInputField(
                    controller: _displayNameController,
                    hintText: 'Display Name',
                    icon: Icons.person_outline_rounded,
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 14),

                  // ── Email ──
                  _neuInputField(
                    controller: _emailController,
                    hintText: 'Email Address',
                    icon: Icons.alternate_email_rounded,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),

                  // ── Password ──
                  _neuInputField(
                    controller: _passwordController,
                    hintText: 'Password',
                    icon: Icons.lock_outline_rounded,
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
                  const SizedBox(height: 14),

                  // ── Confirm Password ──
                  _neuInputField(
                    controller: _confirmPasswordController,
                    hintText: 'Confirm Password',
                    icon: Icons.lock_outline_rounded,
                    obscureText: !_isConfirmPasswordVisible,
                    suffix: GestureDetector(
                      onTap: () => setState(
                        () => _isConfirmPasswordVisible =
                            !_isConfirmPasswordVisible,
                      ),
                      child: Icon(
                        _isConfirmPasswordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: const Color(0xFF9898A8),
                        size: 20,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Create Account Button ──
                  _neuButton(
                    onTap: _isCreating ? null : _createAccountWithEmail,
                    child: _isCreating
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                        : Text(
                            'Create Account',
                            style: GoogleFonts.lexend(
                              color: Colors.white,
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

                  // ── Social Buttons (Google + Facebook) ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Google
                      _neuSocialSquare(
                        onTap: _isGoogleLoading ? null : _signUpWithGoogle,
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

                  const SizedBox(height: 25),

                  // ── Already have an account? ──
                  GestureDetector(
                    onTap: _goToLogin,
                    child: Center(
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.lexend(
                            fontSize: 14,
                            color: const Color(0xFF9898A8),
                            fontWeight: FontWeight.w400,
                          ),
                          children: [
                            const TextSpan(text: 'Already have an account?  '),
                            TextSpan(
                              text: 'Sign In',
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
    required IconData icon,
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
          prefixIcon: Icon(icon, color: const Color(0xFF9898A8), size: 20),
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

  // ── Neumorphic Button ──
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

  // ── Social Button — perfect square ──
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
