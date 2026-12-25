import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'scanner_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController(text: '9899112233');
  final _otpController = TextEditingController();

  bool _isOtpSent = false;
  bool _isLoading = false;
  int _resendCountdown = 0;
  Timer? _countdownTimer;

  final AuthService _auth = AuthService();

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    setState(() => _resendCountdown = 30);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_resendCountdown > 1) {
        setState(() => _resendCountdown--);
      } else {
        setState(() => _resendCountdown = 0);
        timer.cancel();
      }
    });
  }

  Future<void> _handleSendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.length < 10) {
      _showToast('Please enter a valid 10-digit mobile number', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final res = await _auth.sendOtp(phone);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      setState(() => _isOtpSent = true);
      _startCountdown();

      if (res['otp'] != null) {
        _otpController.text = res['otp'].toString();
        _showToast('OTP: ${res['otp']}');
      } else {
        _showToast(res['message'] ?? 'OTP sent to $phone');
      }
    } else {
      _showToast(res['error'] ?? 'Failed to send OTP', isError: true);
    }
  }

  Future<void> _handleVerifyOtp() async {
    final phone = _phoneController.text.trim();
    final otp = _otpController.text.trim();

    if (otp.isEmpty || otp.length < 4) {
      _showToast('Please enter the 6-digit OTP', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final res = await _auth.verifyOtp(phone, otp);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      _showToast('Authentication Successful');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ScannerScreen()),
      );
    } else {
      _showToast(res['error'] ?? 'Invalid OTP code', isError: true);
    }
  }

  void _showToast(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white, fontSize: 13),
        ),
        backgroundColor: isError ? ResponderColors.accent : ResponderColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Clean Minimal Logo
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: ResponderColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCCFBF1)),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.medical_services_outlined,
                      size: 34,
                      color: ResponderColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // App Heading
                const Text(
                  'PRANA Responder',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ResponderColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Emergency Medical & Paramedic Portal',
                  style: TextStyle(
                    fontSize: 13,
                    color: ResponderColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 36),

                // Clean White Card Container
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ResponderColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isOtpSent ? 'VERIFICATION CODE' : 'PARAMEDIC SIGN IN',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: ResponderColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Phone Field
                      const Text(
                        'Mobile Number',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ResponderColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        enabled: !_isOtpSent && !_isLoading,
                        style: const TextStyle(
                          color: ResponderColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter 10-digit number',
                          prefixIcon: const Icon(Icons.phone_outlined, color: ResponderColors.textMuted, size: 20),
                          suffixIcon: _isOtpSent
                              ? TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _isOtpSent = false;
                                      _otpController.clear();
                                    });
                                  },
                                  child: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      color: ResponderColors.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),

                      if (_isOtpSent) ...[
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '6-Digit OTP',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: ResponderColors.textPrimary,
                              ),
                            ),
                            if (_resendCountdown > 0)
                              Text(
                                '${_resendCountdown}s',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: ResponderColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else
                              InkWell(
                                onTap: _isLoading ? null : _handleSendOtp,
                                child: const Text(
                                  'Resend Code',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: ResponderColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          style: const TextStyle(
                            color: ResponderColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 6,
                            fontSize: 16,
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            hintText: '••••••',
                            prefixIcon: Icon(Icons.lock_outline, color: ResponderColors.textMuted, size: 20),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Primary Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : (_isOtpSent ? _handleVerifyOtp : _handleSendOtp),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ResponderColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isOtpSent ? 'Verify & Continue' : 'Send Code',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Subtle hospital badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.shield_outlined, size: 14, color: ResponderColors.textMuted),
                    SizedBox(width: 6),
                    Text(
                      'Hospital Emergency Telemetry Network',
                      style: TextStyle(
                        fontSize: 11,
                        color: ResponderColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
