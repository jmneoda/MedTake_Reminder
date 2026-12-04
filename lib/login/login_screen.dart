import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/validators.dart';
import '../core/widgets/app_logo.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import '../signup/signup_screen.dart';
import 'login_provider.dart';

/// The Login module. It creates its own provider, so nothing else
/// has to be set up in main.dart.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginProvider(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    // On success, AuthGate opens the app by itself.
    await context.read<LoginProvider>().signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  void _openSignUp() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
  }

  Future<void> _forgotPassword() async {
    final loginProvider = context.read<LoginProvider>();
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => _PasswordResetScreen(
          loginProvider: loginProvider,
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );

    if (email != null && mounted) {
      _emailController.text = email;
      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final login = context.watch<LoginProvider>();
    final c = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const AppLogo(size: 170),
                  const SizedBox(height: 8),
                  const Text(
                    'MedTake Reminder',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Medicine Take Reminder',
                    style: TextStyle(color: c.muted),
                  ),
                  const SizedBox(height: 24),
                  AuthCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          AuthTextField(
                            label: 'Email',
                            hint: 'you@email.com',
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: Validators.email,
                            onChanged: (_) => login.clearError(),
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Password',
                            hint: 'Enter your password',
                            controller: _passwordController,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            validator: Validators.loginPassword,
                            onChanged: (_) => login.clearError(),
                            onFieldSubmitted: (_) => _login(),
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
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: login.isLoading
                                  ? null
                                  : _forgotPassword,
                              child: const Text('Forgot password?'),
                            ),
                          ),
                          if (login.errorMessage != null)
                            AuthErrorMessage(message: login.errorMessage!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: login.isLoading ? null : _login,
                            child: login.isLoading
                                ? SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: c.onPrimary,
                                    ),
                                  )
                                : const Text('Login'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't have an account?",
                        style: TextStyle(color: c.muted),
                      ),
                      TextButton(
                        onPressed: _openSignUp,
                        child: const Text('Sign up'),
                      ),
                    ],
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

class _PasswordResetScreen extends StatefulWidget {
  const _PasswordResetScreen({
    required this.loginProvider,
    required this.initialEmail,
  });

  final LoginProvider loginProvider;
  final String initialEmail;

  @override
  State<_PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<_PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  bool _isSubmitting = false;
  bool _emailSent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _backToLogin() {
    Navigator.of(context).pop(_emailController.text.trim());
  }

  Future<void> _sendResetLink() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final sent = await widget.loginProvider.sendPasswordResetEmail(
      email: _emailController.text,
    );
    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      if (sent) _emailSent = true;
      _errorMessage = sent ? null : widget.loginProvider.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  const Center(child: AppLogo(size: 96)),
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: colors.tint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _emailSent
                            ? Icons.mark_email_read_outlined
                            : Icons.lock_outline,
                        size: 38,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _emailSent ? 'Check your email' : 'Reset your password',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_emailSent)
                    Text(
                      'If an account exists for this email, you will receive '
                      'a password reset link. Check your inbox and spam folder.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.muted, height: 1.45),
                    )
                  else
                    Text(
                      'Enter the email you used to register. We will send you '
                      'a link to set a new password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.muted, height: 1.45),
                    ),
                  const SizedBox(height: 20),
                  if (_emailSent)
                    _buildEmailSentContent(colors)
                  else ...[
                    _buildEmailForm(colors),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Remember your password?',
                          style: TextStyle(color: colors.muted),
                        ),
                        TextButton(
                          onPressed: _backToLogin,
                          child: const Text('Sign in'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailForm(AppPalette colors) {
    return AuthCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              label: 'Email',
              hint: 'you@email.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: Validators.email,
              onFieldSubmitted: (_) => _sendResetLink(),
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() => _errorMessage = null);
                }
              },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 4),
              AuthErrorMessage(message: _errorMessage!),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _sendResetLink,
              child: _isSubmitting
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colors.onPrimary,
                      ),
                    )
                  : const Text('Send reset link'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailSentContent(AppPalette colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.line),
          ),
          child: Text(
            'Did not get the email? Check your spam folder, or send it again.',
            style: TextStyle(color: colors.muted, height: 1.4),
          ),
        ),
        if (_errorMessage != null) AuthErrorMessage(message: _errorMessage!),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _backToLogin,
          child: const Text('Back to login'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _isSubmitting ? null : _sendResetLink,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Send again'),
        ),
      ],
    );
  }
}
