import 'package:beatrhyz/home_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OtpPage extends StatefulWidget {
  final String email;
  final String otp;

  const OtpPage({super.key, required this.email, required this.otp});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  bool _isVerifying = false;

  static const Color _bg      = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);

  String get _enteredOtp =>
      _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_isVerifying) return;

    if (_enteredOtp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('6 digit OTP enter pannunga!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_enteredOtp != widget.otp) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wrong OTP! Try again.'),
          backgroundColor: Colors.red,
        ),
      );
      // Wrong OTP — boxes clear panni focus reset panrom
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes[0].requestFocus();
      return;
    }

    // OTP correct — Firebase sign-in pannrom
    setState(() => _isVerifying = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        // No existing session — anonymous sign-in pannrom
        // (session persist aaagum, app restart pannalum HomePagela irukum)
        await FirebaseAuth.instance.signInAnonymously();
      }
      // Else: already signed in (Google/email) — nothing needed

      if (!mounted) return;

      // AuthGate thaana HomePage-ku anuppum,
      // aaana explicit push pottom for reliability
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('❌ [OtpPage] Firebase sign-in failed: $e');
      if (!mounted) return;
      setState(() => _isVerifying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign-in failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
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
                  const SizedBox(height: 40),

                  Text(
                    'Enter OTP',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: const Color(0xFF2C2C3E),
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'OTP sent to ${widget.email}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      color: const Color(0xFF9898A8),
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // OTP boxes
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) {
                      return SizedBox(
                        width: 45,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(12),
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
                          child: TextField(
                            controller: _controllers[i],
                            focusNode: _focusNodes[i],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            maxLength: 1,
                            style: GoogleFonts.lexend(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2C2C3E),
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: _surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (val) {
                              if (val.isNotEmpty && i < 5) {
                                _focusNodes[i + 1].requestFocus();
                              }
                              if (val.isEmpty && i > 0) {
                                _focusNodes[i - 1].requestFocus();
                              }
                              if (i == 5 && val.isNotEmpty) {
                                _verify();
                              }
                            },
                          ),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 40),

                  // Verify button
                  GestureDetector(
                    onTap: _isVerifying ? null : _verify,
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C2E),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.40),
                            blurRadius: 14,
                            offset: const Offset(4, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isVerifying
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              )
                            : Text(
                                'Verify OTP',
                                style: GoogleFonts.lexend(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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
}