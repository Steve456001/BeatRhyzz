import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';

class SmtpService {
  static const String baseUrl = 'https://beatrhyzz.app';

  static String generateOtp() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  static Future<bool> sendOtp({
    required String to,
    required String otp,
  }) async {
    // 3 times try pannudu (server wake up aagurathuku time edukkum)
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        print('📧 OTP send attempt $attempt...');

        final response = await http
            .post(
              Uri.parse('$baseUrl/send-email'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'to': to,
                'subject': 'Your OTP Code - Beatrhyz',
                'body':
                    'Hello!\n\nYour OTP is: $otp\n\nValid for 5 minutes.\n\nDo not share this OTP with anyone.',
              }),
            )
            .timeout(const Duration(seconds: 60)); // 60 sec wait

        print('📬 Response status: ${response.statusCode}');
        print('📬 Response body: ${response.body}');

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true) {
            print('✅ OTP sent successfully!');
            return true;
          }
        }
      } catch (e) {
        print('❌ Attempt $attempt failed: $e');
        if (attempt < 3) {
          // Next attempt ku 3 sec wait pannu
          await Future.delayed(const Duration(seconds: 3));
        }
      }
    }
    return false;
  }
}