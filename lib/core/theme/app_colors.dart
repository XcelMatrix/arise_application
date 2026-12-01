import 'package:flutter/material.dart';

/// Surface colours that change in dark mode.
/// In light mode every value is the original colour from the app.
class AppColors {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static const _darkBg = Color(0xFF12181C);

  /// page background (was Colors.white)
  static Color bg(BuildContext c) => isDark(c) ? _darkBg : Colors.white;

  /// cards (was 0xFFF2F5F8)
  static Color card(BuildContext c) =>
      isDark(c) ? const Color(0xFF1E2A31) : const Color(0xFFF2F5F8);

  /// light-blue panels / buttons (was 0xFFE4F2F9)
  static Color soft(BuildContext c) =>
      isDark(c) ? const Color(0xFF1F3542) : const Color(0xFFE4F2F9);

  /// text fields and borders (was 0xFFD3D3D3 / 0xFFEFEFEF)
  static Color field(BuildContext c) =>
      isDark(c) ? const Color(0xFF2D383F) : const Color(0xFFD3D3D3);

  /// dark-blue text on cards (was 0xFF2C4C5E)
  static Color text(BuildContext c) =>
      isDark(c) ? const Color(0xFFDCE9F0) : const Color(0xFF2C4C5E);

  /// the dark cyan of the app; a lighter cyan in dark mode (same as cyan text)
  static Color accent(BuildContext c) =>
      isDark(c) ? const Color(0xFF8DBFD6) : const Color(0xFF3C6E87);

  /// the border every box has (cards, buttons, panels)
  static Color border(BuildContext c) =>
      isDark(c) ? const Color(0x998DBFD6) : const Color(0x733C6E87);

  /// near-black text (was Colors.black87)
  static Color body(BuildContext c) =>
      isDark(c) ? const Color(0xDDFFFFFF) : Colors.black87;
}

class AppTheme {
  static const _blue = Color(0xFF3C6E87);

  /// Light mode is built the same way as dark mode: the same dark-cyan colour
  /// scheme (buttons, switches, checkboxes, dialogs, progress), white pages and
  /// drawer, soft dividers and dark-cyan pop-up menu text.
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _blue,
      brightness: Brightness.light,
    ).copyWith(primary: _blue, surface: Colors.white);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.white,
      canvasColor: Colors.white,
      drawerTheme: const DrawerThemeData(backgroundColor: Colors.white),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      dividerColor: const Color(0xFFD9E4EA),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: _blue),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: _blue, fontFamily: 'Geist', fontSize: 14),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _blue,
      brightness: Brightness.dark,
    ).copyWith(surface: const Color(0xFF12181C));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF12181C),
      canvasColor: const Color(0xFF12181C),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Color(0xFF12181C),
      ),
      dividerColor: const Color(0xFF2D383F),
      popupMenuTheme: const PopupMenuThemeData(
        textStyle:
            TextStyle(color: Color(0xFF8DBFD6), fontFamily: 'Geist', fontSize: 14),
      ),
    );
  }
}
