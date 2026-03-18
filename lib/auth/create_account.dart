import 'package:beatrhyz/auth/login_page.dart';
import 'package:beatrhyz/home_page.dart';
import 'package:beatrhyz/services/supabase/supabase_user_info_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';

class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  // Controllers for sign-up form fields.
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _firebaseAuth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
  // ✅ ADDED: Service to sync new user data into Supabase user_info table.
  final _userInfoService = SupabaseUserInfoService();

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isCreating = false;
  bool _isGoogleLoading = false;

  Future<void> _saveUserData({
    required User user,
    required String fullName,
    required String email,
    required String method,
    required String password,
  }) async {
    debugPrint(
      '💾 [CreateAccountPage] Saving user data for ${user.uid} via $method',
    );
    // Save user data in Firestore (same structure as your sample style).
    await _firestore.collection('Sign up').doc(user.uid).set({
      'uid': user.uid,
      'email': email,
      'name': fullName,
      'method': method,
      'password': password,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // ✅ ADDED: Sync new user email + displayName into Supabase user_info table.
    // ensureCurrentUserRowExists() creates row if not exists, else patches email.
    await _userInfoService.ensureCurrentUserRowExists(
      displayName: fullName,
      email: email,
    );
    debugPrint(
      '✅ [CreateAccountPage] Supabase user_info sync done for ${user.uid}',
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createAccountWithEmail() async {
    debugPrint('🆕 [CreateAccountPage] Email sign-up started');
    if (_isCreating) {
      return;
    }

    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (fullName.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields.')),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match.')));
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      // Creates user using Firebase Email/Password (same flow as your sample).
      final UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);

      // Stores full name in Firebase user profile.
      await userCredential.user?.updateDisplayName(fullName);

      // Save user profile to Firestore after registration.
      await _saveUserData(
        user: userCredential.user!,
        fullName: fullName,
        email: email,
        method: 'email',
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        await _saveUserData(
          user: user,
          method: 'email',
          fullName: fullName,
          email: email,
          password: password,
        );
      }
      debugPrint('✅ [CreateAccountPage] Email sign-up success: $email');

      if (!mounted) {
        return;
      }

      // After successful account creation, go directly to Home screen.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint(
        '❌ [CreateAccountPage] Email sign-up Firebase error: ${error.code}',
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Account creation failed.')),
      );
    } catch (error) {
      debugPrint('❌ [CreateAccountPage] Email sign-up failed: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account creation failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  Future<void> _signUpWithGoogle() async {
    debugPrint('🔵 [CreateAccountPage] Google sign-up started');
    if (_isGoogleLoading) {
      return;
    }

    setState(() {
      _isGoogleLoading = true;
    });

    try {
      // Opens Google account selection.
      final account = await _googleSignIn.signIn();
      if (!mounted) {
        return;
      }

      if (account == null) {
        debugPrint('⚠️ [CreateAccountPage] Google sign-up cancelled');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google sign-up canceled.')),
        );
        return;
      }

      // Gets Google auth tokens.
      final googleAuth = await account.authentication;
      if (googleAuth.idToken == null || googleAuth.accessToken == null) {
        throw FirebaseAuthException(
          code: 'missing-google-token',
          message: 'Google token is missing. Please try again.',
        );
      }

      // Converts Google tokens into Firebase credential and signs in.
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuth.accessToken,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );

      final user = userCredential.user;
      if (user != null) {
        await _saveUserData(
          user: user,
          method: 'google',
          fullName: user.displayName ?? '',
          email: user.email ?? '',
          password: '',
        );
      }
      debugPrint(
        '✅ [CreateAccountPage] Google sign-up success: ${user?.email ?? account.email}',
      );

      if (!mounted) {
        return;
      }

      // After Google sign-up/sign-in success, go to Home screen.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint(
        '❌ [CreateAccountPage] Google sign-up Firebase error: ${error.code}',
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Google sign-up failed.')),
      );
    } catch (error) {
      debugPrint('❌ [CreateAccountPage] Google sign-up failed: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-up failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
        });
      }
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
                    'Get Started',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create your account',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _inputField(
                    controller: _fullNameController,
                    hintText: 'Full Name',
                    icon: Icons.person_outline,
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 10),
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
                  const SizedBox(height: 10),
                  _inputField(
                    controller: _confirmPasswordController,
                    hintText: 'Confirm Password',
                    icon: Icons.lock_outline,
                    obscureText: !_isConfirmPasswordVisible,
                    trailing: IconButton(
                      onPressed: () {
                        setState(() {
                          _isConfirmPasswordVisible =
                              !_isConfirmPasswordVisible;
                        });
                      },
                      icon: Icon(
                        _isConfirmPasswordVisible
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
                        onPressed: _isCreating ? null : _createAccountWithEmail,
                        style: ElevatedButton.styleFrom(
                          shadowColor: Colors.transparent,
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          _isCreating ? 'CREATING...' : 'CREATE ACCOUNT',
                          style: GoogleFonts.lexend(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontSize: 14,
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
                        ? 'Signing up with Google...'
                        : 'Sign up with Google',
                    onTap: _isGoogleLoading ? null : _signUpWithGoogle,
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
                  const SizedBox(height: 14),
                  Text(
                    'Already have an account?',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  TextButton(
                    onPressed: _goToLogin,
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
                      'Sign In',
                      style: GoogleFonts.lexend(
                        color: const Color(0xFFA540FF),
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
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