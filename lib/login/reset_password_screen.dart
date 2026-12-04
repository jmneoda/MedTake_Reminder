import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/validators.dart';
import '../core/widgets/app_logo.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import 'login_provider.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatelessWidget {
  const ResetPasswordScreen({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginProvider(),
      child: _ResetPasswordView(code: code),
    );
  }
}

class _ResetPasswordView extends StatefulWidget {
  const _ResetPasswordView({required this.code});

  final String code;

  @override
  State<_ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<_ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _email;
  String? _errorMessage;
  bool _isVerifying = true;
  bool _isSaving = false;
  bool _isComplete = false;
  bool _hidePassword = true;
  bool _hideConfirmation = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifyCode());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _verifyCode() async {
    final provider = context.read<LoginProvider>();
    final email = await provider.verifyPasswordResetCode(widget.code);
    if (!mounted) return;

    setState(() {
      _isVerifying = false;
      _email = email;
      _errorMessage = email == null ? provider.errorMessage : null;
    });
  }

  Future<void> _saveNewPassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final provider = context.read<LoginProvider>();
    final saved = await provider.confirmPasswordReset(
      code: widget.code,
      newPassword: _passwordController.text,
    );
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      _isComplete = saved;
      _errorMessage = saved ? null : provider.errorMessage;
    });
  }

  void _backToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const AppLogo(size: 110),
                  const SizedBox(height: 8),
                  Text(
                    _isComplete ? 'Password updated' : 'Set a new password',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_isVerifying)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    )
                  else if (_isComplete)
                    AuthCard(
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 52,
                            color: colors.ok,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your new password is saved to your Firebase '
                            'account for ${_email ?? 'your email'}.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _backToLogin,
                            child: const Text('Return to sign in'),
                          ),
                        ],
                      ),
                    )
                  else if (_email == null)
                    AuthCard(
                      child: Column(
                        children: [
                          AuthErrorMessage(
                            message:
                                _errorMessage ??
                                'This reset link is invalid or expired. '
                                    'Request a new one.',
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: _backToLogin,
                            child: const Text('Back to sign in'),
                          ),
                        ],
                      ),
                    )
                  else
                    AuthCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resetting password for $_email',
                              style: TextStyle(color: colors.muted),
                            ),
                            const SizedBox(height: 16),
                            AuthTextField(
                              label: 'New password',
                              hint: 'At least 8 characters',
                              controller: _passwordController,
                              obscureText: _hidePassword,
                              textInputAction: TextInputAction.next,
                              validator: Validators.password,
                              suffixIcon: IconButton(
                                tooltip: _hidePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              label: 'Confirm new password',
                              controller: _confirmPasswordController,
                              obscureText: _hideConfirmation,
                              textInputAction: TextInputAction.done,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please confirm your new password';
                                }
                                if (value != _passwordController.text) {
                                  return 'Passwords do not match';
                                }
                                return null;
                              },
                              onFieldSubmitted: (_) => _saveNewPassword(),
                              suffixIcon: IconButton(
                                tooltip: _hideConfirmation
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _hideConfirmation
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _hideConfirmation = !_hideConfirmation,
                                ),
                              ),
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              AuthErrorMessage(message: _errorMessage!),
                            ],
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _isSaving ? null : _saveNewPassword,
                              child: _isSaving
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: colors.onPrimary,
                                      ),
                                    )
                                  : const Text('Save new password'),
                            ),
                          ],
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
