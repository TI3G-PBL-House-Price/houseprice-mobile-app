import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/session/auth_session.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../routes.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';

/// Halaman Pendaftaran Akun / Register.
/// Referensi: docs/docs/design-system.md § 3C & docs/docs/testing.md § 2A
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmPasswordError;

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    String? nameErr;
    final emailErr = AppValidators.validateEmail(email);
    final phoneErr = AppValidators.validatePhone(phone);
    String? passwordErr;
    String? confirmPasswordErr;

    // Validasi Nama Lengkap
    if (name.isEmpty) {
      nameErr = 'Nama lengkap tidak boleh kosong';
    } else if (name.length < 3) {
      nameErr = 'Nama lengkap minimal 3 karakter';
    }

    // Validasi Kata Sandi
    if (password.isEmpty) {
      passwordErr = 'Kata sandi tidak boleh kosong';
    } else if (password.length < 8) {
      passwordErr = 'Kata sandi minimal 8 karakter';
    }

    // Validasi Konfirmasi Kata Sandi
    if (confirmPassword.isEmpty) {
      confirmPasswordErr =
          'Konfirmasi kata sandi tidak boleh kosong';
    } else if (confirmPassword != password) {
      confirmPasswordErr = 'Konfirmasi kata sandi tidak cocok';
    }

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _phoneError = phoneErr;
      _passwordError = passwordErr;
      _confirmPasswordError = confirmPasswordErr;
    });

    return nameErr == null &&
        emailErr == null &&
        phoneErr == null &&
        passwordErr == null &&
        confirmPasswordErr == null;
  }

  Future<void> _handleRegister() async {
    if (!_validateForm()) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    setState(() => _isLoading = true);

    String? errorMsg;

    if (AuthSession.isTestMode) {
      AuthSession.register(
        name: name,
        email: email,
        password: password,
      );
    } else {
      errorMsg = await AuthSession.registerWithBackend(
        name: name,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        phoneNumber: phone.isEmpty ? null : phone,
      );
    }

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (errorMsg != null) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.alertRed,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pendaftaran berhasil! Akun $email siap digunakan untuk login.',
        ),
        backgroundColor: AppColors.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(
                context,
                AppRoutes.login,
              );
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                const AuthHeader(
                  title: 'Buat Akun Baru',
                  subtitle:
                      'Daftar sekarang untuk menyimpan riwayat estimasi dan simulasi KPR ke cloud',
                ),
                const SizedBox(height: AppSizes.xxl),

                // Form Container
                Container(
                  padding: const EdgeInsets.all(AppSizes.xl),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(
                      AppSizes.radiusLg,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryNavy.withValues(
                          alpha: 0.06,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Field Nama Lengkap
                      AuthTextField(
                        label: 'Nama Lengkap',
                        hint: 'Contoh: Budi Santoso',
                        prefixIcon: Icons.person_outline_rounded,
                        controller: _nameController,
                        keyboardType: TextInputType.name,
                        errorText: _nameError,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.base),

                      // Field Email
                      AuthTextField(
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

                      // Field Nomor HP (Opsional)
                      AuthTextField(
                        label: 'Nomor HP (Opsional)',
                        hint: '08xxxxxxxxxx atau +628xxxxxxxxxx',
                        prefixIcon: Icons.phone_outlined,
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        errorText: _phoneError,
                        onChanged: (_) {
                          if (_phoneError != null) {
                            setState(() => _phoneError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.base),

                      // Field Kata Sandi
                      AuthTextField(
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
                      const SizedBox(height: AppSizes.base),

                      // Field Konfirmasi Kata Sandi
                      AuthTextField(
                        label: 'Konfirmasi Kata Sandi',
                        hint: 'Ulangi kata sandi Anda',
                        prefixIcon: Icons.lock_outline,
                        controller: _confirmPasswordController,
                        isPassword: true,
                        errorText: _confirmPasswordError,
                        onChanged: (_) {
                          if (_confirmPasswordError != null) {
                            setState(
                              () => _confirmPasswordError = null,
                            );
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.xl),

                      // Tombol Daftar CTA
                      GradientButton(
                        text: _isLoading
                            ? 'Mendaftarkan...'
                            : 'Daftar Akun Baru',
                        icon: _isLoading
                            ? null
                            : Icons.person_add_alt_1_rounded,
                        onPressed:
                            _isLoading ? null : _handleRegister,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.xl),

                // Footer link ke Login
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Sudah punya akun? ',
                      style: AppTypography.bodyRegular,
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.login,
                        );
                      },
                      child: Text(
                        'Masuk di Sini',
                        style: AppTypography.inputContent.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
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