import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../../home/home_shell.dart';
import '../../login/login_screen.dart';
import '../../login/reset_password_screen.dart';
import 'auth_session.dart';

/// Shows Login when nobody is logged in, and the app when someone is.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!kIsWeb) {
          return const _AuthContent();
        }

        final width = constraints.maxWidth.clamp(0, 380).toDouble();
        final height = (constraints.maxHeight - 32).clamp(0, 820).toDouble();
        return ColoredBox(
          color: c.line,
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: Navigator(
                      onGenerateRoute: (settings) => MaterialPageRoute<void>(
                        settings: settings,
                        builder: (_) => const _AuthContent(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AuthContent extends StatelessWidget {
  const _AuthContent();

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      final resetCode = _passwordResetCode(Uri.base);
      if (resetCode != null) {
        return ResetPasswordScreen(code: resetCode);
      }
    }

    final session = context.watch<AuthSession>();

    if (!session.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!session.isLoggedIn) {
      return const LoginScreen();
    }
    return const HomeShell();
  }
}

String? _passwordResetCode(Uri uri) {
  if (uri.queryParameters['mode'] == 'resetPassword') {
    final code = uri.queryParameters['oobCode'];
    if (code != null && code.isNotEmpty) return code;
  }

  for (final parameter in const ['link', 'continueUrl']) {
    final nestedLink = uri.queryParameters[parameter];
    if (nestedLink == null) continue;

    final nestedUri = Uri.tryParse(nestedLink);
    if (nestedUri == null) continue;

    final code = _passwordResetCode(nestedUri);
    if (code != null) return code;
  }

  return null;
}
