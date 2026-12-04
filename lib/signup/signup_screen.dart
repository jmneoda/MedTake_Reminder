import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/validators.dart';
import '../core/widgets/app_logo.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import 'signup_provider.dart';

/// The Sign Up (Register) module. It creates its own provider.
class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SignUpProvider(),
      child: const _SignUpView(),
    );
  }
}

class _SignUpView extends StatefulWidget {
  const _SignUpView();

  @override
  State<_SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<_SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _birthdateController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _gender;
  bool _hidePassword = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _birthdateController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthdate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    _birthdateController.text = _formatBirthdate(picked);
  }

  String _formatBirthdate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year} '
        '(${weekdays[date.weekday - 1]})';
  }

  Future<void> _signUp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ok = await context.read<SignUpProvider>().signUp(
      fullName:
          '${_firstNameController.text.trim()} '
          '${_lastNameController.text.trim()}',
      birthdate: _birthdateController.text,
      gender: _gender!,
      email: _emailController.text,
      mobileNumber: _mobileController.text,
      address: _addressController.text,
      password: _passwordController.text,
    );

    // Close this screen so the app (opened by AuthGate) is visible.
    if (ok == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _backToLogin() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final signUp = context.watch<SignUpProvider>();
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
                  const AppLogo(size: 130),
                  const SizedBox(height: 4),
                  const Text(
                    'Create account',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('MedTake Reminder', style: TextStyle(color: c.muted)),
                  const SizedBox(height: 20),
                  AuthCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AuthTextField(
                                  label: 'First name',
                                  hint: 'Maria',
                                  controller: _firstNameController,
                                  keyboardType: TextInputType.name,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[\p{L} ]', unicode: true),
                                    ),
                                  ],
                                  textInputAction: TextInputAction.next,
                                  validator: Validators.fullName,
                                  onChanged: (_) => signUp.clearError(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: AuthTextField(
                                  label: 'Last name',
                                  hint: 'Santos',
                                  controller: _lastNameController,
                                  keyboardType: TextInputType.name,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[\p{L} ]', unicode: true),
                                    ),
                                  ],
                                  textInputAction: TextInputAction.next,
                                  validator: Validators.fullName,
                                  onChanged: (_) => signUp.clearError(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Birthdate',
                            hint: 'Month day, year (weekday)',
                            controller: _birthdateController,
                            readOnly: true,
                            textInputAction: TextInputAction.next,
                            validator: (value) => value == null || value.isEmpty
                                ? 'Please select your birthdate'
                                : null,
                            onTap: _selectBirthdate,
                            suffixIcon: const Icon(
                              Icons.calendar_today_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Gender',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                initialValue: _gender,
                                decoration: const InputDecoration(
                                  hintText: 'Select gender',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Female',
                                    child: Text('Female'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Male',
                                    child: Text('Male'),
                                  ),
                                ],
                                validator: (value) => value == null
                                    ? 'Please select your gender'
                                    : null,
                                onChanged: (value) {
                                  setState(() => _gender = value);
                                  signUp.clearError();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Email',
                            hint: 'you@email.com',
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: Validators.email,
                            onChanged: (_) => signUp.clearError(),
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Mobile number (+63)',
                            hint: '9XXXXXXXXX',
                            controller: _mobileController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            textInputAction: TextInputAction.next,
                            validator: Validators.philippinesMobileNumber,
                            onChanged: (_) => signUp.clearError(),
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Address',
                            hint: 'Enter your address',
                            controller: _addressController,
                            keyboardType: TextInputType.streetAddress,
                            textInputAction: TextInputAction.next,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Please enter your address'
                                : null,
                            onChanged: (_) => signUp.clearError(),
                          ),
                          const SizedBox(height: 12),
                          AuthTextField(
                            label: 'Password',
                            hint: 'At least 8 characters',
                            controller: _passwordController,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            validator: Validators.password,
                            onChanged: (_) => signUp.clearError(),
                            onFieldSubmitted: (_) => _signUp(),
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
                          if (signUp.errorMessage != null)
                            AuthErrorMessage(message: signUp.errorMessage!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: signUp.isLoading ? null : _signUp,
                            child: signUp.isLoading
                                ? SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: c.onPrimary,
                                    ),
                                  )
                                : const Text('Sign up'),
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
                        'Already have an account?',
                        style: TextStyle(color: c.muted),
                      ),
                      TextButton(
                        onPressed: _backToLogin,
                        child: const Text('Sign in'),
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
