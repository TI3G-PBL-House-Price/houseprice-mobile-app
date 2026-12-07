import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/theme/app_color_palette.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../routes.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';

/// Halaman Masuk Akun / Login.
/// Referensi: docs/docs/design-system.md § 3C & docs/docs/testing.md § 2A
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final emailErr = AppValidators.validateEmail(email);
    String? passwordErr;

    if (password.isEmpty) {
      passwordErr = 'Kata sandi tidak boleh kosong';
    } else if (password.length < 8) {
      passwordErr = 'Kata sandi minimal 8 karakter';
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passwordErr;
    });

    return emailErr == null && passwordErr == null;
  }

  Future<void> _handleLogin() async {
    if (!_validateForm()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    String? errorMsg;
    if (AuthSession.isTestMode) {
      errorMsg = AuthSession.login(email, password);
    } else {
      errorMsg = await AuthSession.loginWithBackend(email, password);
    }

    if (!mounted) return;
    final c = context.colors;
    setState(() => _isLoading = false);

    if (errorMsg == null) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Login berhasil! Selamat datang, ${AuthSession.currentUserName ?? email}.',
          ),
          backgroundColor: c.success,
          duration: const Duration(seconds: 2),
        ),
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.landing);
      }
    } else {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: c.danger,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.landing);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeader(
                  title: 'Selamat Datang',
                  subtitle:
                      'Masuk ke akun HousePrice Anda untuk mengakses seluruh fitur estimasi dan simulasi',
                ),
                const SizedBox(height: AppSizes.xxl),
                Container(
                  padding: const EdgeInsets.all(AppSizes.xl),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLg),
                    border: Border.all(color: c.border),
                    boxShadow: c.isDark
                        ? null
                        : [
                            BoxShadow(
                              color: const Color(0xFF0B192E)
                                  .withValues(alpha: 0.05),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthTextField(
                        semanticsId: 'login_email_input',
                        label: 'Alamat Email',
                        hint: 'nama@domain.com',
                        prefixIcon: Icons.email_outlined,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        errorText: _emailError,
                        onChanged: (_) {
                          if (_emailError != null) {
                            setState(() => _emailError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.base),
                      AuthTextField(
                        semanticsId: 'login_password_input',
                        label: 'Kata Sandi',
                        hint: 'Minimal 8 karakter',
                        prefixIcon: Icons.lock_outline,
                        controller: _passwordController,
                        isPassword: true,
                        errorText: _passwordError,
                        onChanged: (_) {
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.xl),
                      GradientButton(
                        semanticsId: 'login_submit_button',
                        text: _isLoading ? 'Memverifikasi...' : 'Masuk ke Akun',
                        icon: _isLoading ? null : Icons.login_rounded,
                        onPressed: _isLoading ? null : _handleLogin,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Belum punya akun? ',
                      style: AppTypography.bodyRegular.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    Semantics(
                      identifier: 'login_register_link',
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pushReplacementNamed(
                            context,
                            AppRoutes.register,
                          );
                        },
                        child: Text(
                          'Daftar Sekarang',
                          style: AppTypography.inputContent.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
