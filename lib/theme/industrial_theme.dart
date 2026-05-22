import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Paleta industrial Dark Mode + Amber Diponto.
abstract final class IndustrialTheme {
  static const Color fundo = Color(0xFF0F172A);
  static const Color card = Color(0xFF1E293B);
  static const Color borda = Color(0xFF334155);
  static const Color textoSecundario = Color(0xFF94A3B8);

  static ThemeData darkShell() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: fundo,
      colorScheme: const ColorScheme.dark(
        primary: kDipontoAmber,
        onPrimary: kDipontoNavy,
        surface: card,
        onSurface: Colors.white,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: fundo,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: Colors.white,
        iconTheme: IconThemeData(color: kDipontoAmber),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: const DividerThemeData(color: borda),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(borda),
        dataRowColor: WidgetStateProperty.all(card),
        headingTextStyle: const TextStyle(
          color: kDipontoAmber,
          fontWeight: FontWeight.bold,
        ),
        dataTextStyle: const TextStyle(color: Colors.white),
      ),
    );
  }
}
