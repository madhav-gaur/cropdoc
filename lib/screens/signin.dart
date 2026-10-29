import 'dart:async';
import 'dart:developer' as developer;

import 'package:cropdoc/components/buttons.dart';
import 'package:cropdoc/components/text_field.dart';
import 'package:cropdoc/router/routes.dart';
import 'package:cropdoc/services/api_client.dart';
import 'package:cropdoc/services/auth_service.dart';
import 'package:cropdoc/themes/app_colors.dart';
import 'package:cropdoc/themes/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class SignIn extends ConsumerStatefulWidget {
  const SignIn({super.key});

  @override
  ConsumerState<SignIn> createState() => _SignInState();
}

class _SignInState extends ConsumerState<SignIn> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _error;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await ref
          .read(authServiceProvider)
          .signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (mounted) context.go(AppRoutes.home);
    } catch (error, stackTrace) {
      developer.log(
        'Failed to sign in with email and password.',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _error = switch (error) {
            ApiException(:final message) => message,
            AuthServiceException(:final message) => message,
            TimeoutException() =>
              'The server took too long to respond. Please try again.',
            _ => 'Could not sign in. Please try again.',
          };
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -34,
            right: -24,
            child: Transform.rotate(
              angle: -0.56,
              child: Opacity(
                opacity: 0.95,
                child: SvgPicture.asset(
                  'assets/svg/Leaf 8.svg',
                  width: 180,
                  height: 170,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF2B8A5A),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -62,
            left: -42,
            child: Transform.rotate(
              angle: 2.5,
              child: Opacity(
                opacity: 0.95,
                child: SvgPicture.asset(
                  'assets/svg/Leaf 7.svg',
                  width: 210,
                  height: 190,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF2B8A5A),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: 360,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: BoxDecoration(
                    color: Colors.white70,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Login',
                          textAlign: TextAlign.center,
                          style: AppFonts.screenTitle.copyWith(
                            fontSize: 32,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Enter your email.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _passwordController,
                          label: 'Password',
                          isPassword: true,
                          validator: (value) {
                            if ((value ?? '').isEmpty) {
                              return 'Enter your password.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        if (_error != null) ...[
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        PrimaryButton(
                          label: 'Login',
                          onPressed: _handleSignIn,
                          isLoading: _isLoading,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "Don't have a account?",
                          textAlign: TextAlign.center,
                          style: AppFonts.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        PrimaryButton(
                          label: 'Register',
                          onPressed: () => context.go(AppRoutes.signup),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
