import 'package:flutter/material.dart';

/// The three color choices in Settings.
enum AppAccent {
  teal('Ocean Teal'),
  blue('Calm Blue'),
  purple('Soft Purple');

  const AppAccent(this.label);

  final String label;

  Color primary(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (this) {
      case AppAccent.teal:
        return dark ? const Color(0xFF5CCFD1) : const Color(0xFF0B6F71);
      case AppAccent.blue:
        return dark ? const Color(0xFF8AB4F8) : const Color(0xFF1F5FBF);
      case AppAccent.purple:
        return dark ? const Color(0xFFC1AAFF) : const Color(0xFF6B4EB8);
    }
  }

  /// Soft background behind the selected tab, tiles, and the avatar.
  Color tint(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    switch (this) {
      case AppAccent.teal:
        return dark ? const Color(0xFF1E4A4C) : const Color(0xFFD3EBEB);
      case AppAccent.blue:
        return dark ? const Color(0xFF1F3A63) : const Color(0xFFD9E6FB);
      case AppAccent.purple:
        return dark ? const Color(0xFF3B2F63) : const Color(0xFFE6DFFA);
    }
  }
}

/// All colors of the app. Read them with `context.colors`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.tint,
    required this.background,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.error,
    required this.errorBg,
    required this.ok,
    required this.okBg,
    required this.warn,
  });

  factory AppPalette.from(AppAccent accent, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return AppPalette(
      primary: accent.primary(brightness),
      onPrimary: dark ? const Color(0xFF0F1A24) : Colors.white,
      tint: accent.tint(brightness),
      background: dark ? const Color(0xFF0F1A24) : const Color(0xFFEEF3F8),
      card: dark ? const Color(0xFF1A2A38) : Colors.white,
      text: dark ? const Color(0xFFE8F0F6) : const Color(0xFF15324A),
      muted: dark ? const Color(0xFFA3B5C5) : const Color(0xFF566A7C),
      line: dark ? const Color(0xFF2E4356) : const Color(0xFFD9E2EA),
      error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E),
      errorBg: dark ? const Color(0xFF3A1F1F) : const Color(0xFFFBE9E7),
      ok: dark ? const Color(0xFF7FD69A) : const Color(0xFF1B6B3A),
      okBg: dark ? const Color(0xFF1F3A2A) : const Color(0xFFE3F4E8),
      warn: dark ? const Color(0xFFF2B95A) : const Color(0xFF8A5A00),
    );
  }

  final Color primary;
  final Color onPrimary;
  final Color tint;
  final Color background;
  final Color card;
  final Color text;
  final Color muted;
  final Color line;
  final Color error;
  final Color errorBg;
  final Color ok;
  final Color okBg;
  final Color warn;

  @override
  AppPalette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? tint,
    Color? background,
    Color? card,
    Color? text,
    Color? muted,
    Color? line,
    Color? error,
    Color? errorBg,
    Color? ok,
    Color? okBg,
    Color? warn,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      tint: tint ?? this.tint,
      background: background ?? this.background,
      card: card ?? this.card,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      error: error ?? this.error,
      errorBg: errorBg ?? this.errorBg,
      ok: ok ?? this.ok,
      okBg: okBg ?? this.okBg,
      warn: warn ?? this.warn,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okBg: Color.lerp(okBg, other.okBg, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
    );
  }
}

/// Use `context.colors.primary`, `context.colors.muted`, and so on.
extension AppColorsContext on BuildContext {
  AppPalette get colors => Theme.of(this).extension<AppPalette>()!;
}

class AppTheme {
  static ThemeData build(AppAccent accent, Brightness brightness) {
    final c = AppPalette.from(accent, brightness);

    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.primary,
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          onPrimary: c.onPrimary,
          error: c.error,
          surface: c.card,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

    return base.copyWith(
      extensions: [c],
      scaffoldBackgroundColor: c.background,
      textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        hintStyle: TextStyle(color: c.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: border(c.line),
        enabledBorder: border(c.line),
        focusedBorder: border(c.primary, 2),
        errorBorder: border(c.error),
        focusedErrorBorder: border(c.error, 2),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: c.primary, width: 1.5),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      // Bottom icon bar: icon in a pill, name below (as in the UI design).
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.tint,
        height: 80,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? c.text : c.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 24, color: selected ? c.primary : c.muted);
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
