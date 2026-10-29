import 'dart:async';
import 'dart:developer' as developer;

import 'package:cropdoc/router/routes.dart';
import 'package:cropdoc/services/api_client.dart';
import 'package:cropdoc/services/auth_service.dart';
import 'package:cropdoc/themes/app_colors.dart';
import 'package:cropdoc/themes/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OtpVerification extends ConsumerStatefulWidget {
  const OtpVerification({
    super.key,
    this.email = '',
    this.fullName,
    this.password,
  });

  final String email;
  final String? fullName;
  final String? password;

  @override
  ConsumerState<OtpVerification> createState() => _OtpVerificationState();
}

class _OtpVerificationState extends ConsumerState<OtpVerification> {
  static const _otpLength = 6;

  final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );
  bool _hasIncompleteOtp = false;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  bool get _isComplete =>
      _controllers.every((controller) => controller.text.trim().isNotEmpty);

  void _onCodeChanged(int index, String value) {
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'[^0-9]'), '').split('');
      for (var i = 0; i < _otpLength; i++) {
        final sourceIndex = i + index;
        if (sourceIndex >= _otpLength || i >= digits.length) break;
        _controllers[sourceIndex].text = digits[i];
      }
      final next = (index + digits.length).clamp(0, _otpLength - 1);
      _focusNodes[next].requestFocus();
    } else if (value.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {
      _hasIncompleteOtp = false;
      _error = null;
    });
  }

  Future<void> _verify() async {
    if (_isVerifying) return;
    if (!_isComplete) {
      setState(() => _hasIncompleteOtp = true);
      return;
    }

    final otp = _controllers.map((controller) => controller.text).join();
    setState(() {
      _isVerifying = true;
      _error = null;
      _hasIncompleteOtp = false;
    });

    try {
      final authService = ref.read(authServiceProvider);
      if (widget.fullName != null || widget.password != null) {
        await authService.completeRegistration(
          email: widget.email,
          otp: otp,
          fullName: widget.fullName,
          password: widget.password,
        );
      } else {
        await authService.verifyOtp(email: widget.email, otp: otp);
      }
      if (mounted) context.go(AppRoutes.home);
    } catch (error, stackTrace) {
      developer.log(
        'OTP verification failed.',
        error: error,
        stackTrace: stackTrace,
        name: 'cropdoc.auth',
      );
      if (mounted) {
        setState(() {
          _error = switch (error) {
            ApiException(:final message) => message,
            AuthServiceException(:final message) => message,
            TimeoutException() =>
              'The server took too long to respond. Please try again.',
            _ => 'Could not verify the OTP. Please try again.',
          };
        });
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_isResending) return;
    setState(() {
      _isResending = true;
      _error = null;
    });

    try {
      await ref.read(authServiceProvider).sendOtp(email: widget.email);
      for (final controller in _controllers) {
        controller.clear();
      }
      if (mounted) {
        setState(() => _hasIncompleteOtp = false);
        _focusNodes.first.requestFocus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A new OTP has been sent.')),
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'OTP resend failed.',
        error: error,
        stackTrace: stackTrace,
        name: 'cropdoc.auth',
      );
      if (mounted) {
        setState(() {
          _error = switch (error) {
            ApiException(:final message) => message,
            AuthServiceException(:final message) => message,
            TimeoutException() =>
              'The server took too long to respond. Please try again.',
            _ => 'Could not resend the OTP. Please try again.',
          };
        });
      }
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Widget _buildOtpField(int index) {
    return SizedBox(
      width: 50,
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        style: AppFonts.screenTitle.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: AppColors.primary,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.65),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.error),
          ),
        ),
        onChanged: (value) => _onCodeChanged(index, value),
        onSubmitted: (_) => _verify(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayEmail = widget.email.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 26),
              Text(
                'OTP Verification',
                style: AppFonts.screenTitle.copyWith(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  style: AppFonts.body.copyWith(
                    color: AppColors.primary,
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(
                      text:
                          'Enter the verification code we just sent on your\n',
                    ),
                    TextSpan(
                      text: displayEmail.isEmpty
                          ? 'email address.'
                          : displayEmail,
                      style: AppFonts.body.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_otpLength, _buildOtpField),
              ),
              if (_hasIncompleteOtp || _error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error ?? 'Enter the complete OTP.',
                  style: AppFonts.caption.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Verify'),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _resendOtp,
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                child: Text.rich(
                  TextSpan(
                    style: AppFonts.caption.copyWith(color: AppColors.primary),
                    children: const [
                      TextSpan(text: "Didn't received code? "),
                      TextSpan(
                        text: 'Resend',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
