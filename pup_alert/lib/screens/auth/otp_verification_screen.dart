import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../dashboard/dashboard_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String targetDestination; // Email (kept for compatibility)
  final String userRole;
  final String userName;
  final String firstName;
  final String studentId;
  final String uid;
  final String phoneNumber;
  final MultiFactorResolver? mfaResolver;
  final PhoneMultiFactorInfo? mfaPhoneInfo;

  const OtpVerificationScreen({
    super.key,
    required this.targetDestination,
    required this.userRole,
    required this.userName,
    required this.firstName,
    required this.studentId,
    required this.uid,
    this.phoneNumber = '',
    this.mfaResolver,
    this.mfaPhoneInfo,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _authService = AuthService();

  int _countdownSeconds = 60;
  Timer? _timer;
  bool _isVerifying = false;
  bool _isSending = false;
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _sendCode();
  }

  void _startCountdownTimer() {
    _timer?.cancel();
    setState(() => _countdownSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds > 0) {
        setState(() => _countdownSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _sendCode() async {
    setState(() {
      _isSending = true;
      _statusMessage = 'Sending verification link to your PUP email...';
    });

    final result = await _authService.sendVerificationEmail();
    debugPrint('VERIFY EMAIL: $result');
    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _isSending = false;
        _statusMessage =
            'Link sent! Check your PUP email inbox and Junk folder.';
      });
      _startCountdownTimer();
    } else {
      final msg = result['message']?.toString() ?? 'Failed to send email.';
      setState(() {
        _isSending = false;
        _statusMessage = msg;
        _countdownSeconds = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFD32F2F),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _handleVerify() async {
    setState(() => _isVerifying = true);

    final result = await _authService.checkEmailVerified(
      userRole: widget.userRole,
      userName: widget.userName,
      firstName: widget.firstName,
      studentId: widget.studentId,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (result['success'] == true) {
      final verifiedName = result['name']?.toString() ?? widget.userName;
      final verifiedFirstName =
          result['firstName']?.toString() ?? widget.firstName;
      final verifiedStudentId =
          result['studentId']?.toString() ?? widget.studentId;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification Successful! Welcome to PUP ALERT.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => DashboardScreen(
            userRole: widget.userRole,
            userName: verifiedName,
            firstName: verifiedFirstName,
            studentId: verifiedStudentId,
          ),
        ),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Email not verified yet. Click the link in the email, then try again.',
          ),
          backgroundColor: const Color(0xFFD32F2F),
        ),
      );
    }
  }

  void _handleResend() {
    if (_countdownSeconds > 0 || _isSending) return;
    _sendCode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F9),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD32F2F).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.email_outlined,
                        size: 48,
                        color: Color(0xFFD32F2F),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    const Text(
                      'Email Verification',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD32F2F),
                      ),
                    ),
                    const SizedBox(height: 8),

                    const Text(
                      "We sent a verification link to your PUP email. Click it, then tap I've verified. Check Junk too.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Color(0xFF616161)),
                    ),
                    const SizedBox(height: 20),

                    // Status notice banner
                    if (_statusMessage.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusMessage,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Verify Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _handleVerify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD32F2F),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: _isVerifying
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                "I've verified",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Resend Code with 60s countdown timer
                    InkWell(
                      onTap: (_countdownSeconds == 0 && !_isSending)
                          ? _handleResend
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          _isSending
                              ? 'Sending new link...'
                              : (_countdownSeconds > 0
                                    ? 'Resend link in ${_countdownSeconds}s'
                                    : 'Resend Verification Email'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: (_countdownSeconds > 0 || _isSending)
                                ? Colors.grey
                                : const Color(0xFFD32F2F),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Secured by Firebase',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
