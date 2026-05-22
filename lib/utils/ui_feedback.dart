import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// SnackBars padronizados — feedback industrial consistente.
abstract final class UiFeedback {
  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    _exibir(
      context,
      message: message,
      fundo: const Color(0xFF14532D),
      icone: Icons.check_circle_outline,
      corIcone: Colors.greenAccent,
      duracao: duration,
    );
  }

  static void showWarning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _exibir(
      context,
      message: message,
      fundo: kDipontoAmber,
      icone: Icons.warning_amber_rounded,
      corIcone: kDipontoNavy,
      corTexto: kDipontoNavy,
      duracao: duration,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _exibir(
      context,
      message: message,
      fundo: const Color(0xFF7F1D1D),
      icone: Icons.error_outline,
      corIcone: Colors.redAccent,
      duracao: duration,
    );
  }

  static void _exibir(
    BuildContext context, {
    required String message,
    required Color fundo,
    required IconData icone,
    required Color corIcone,
    Color corTexto = Colors.white,
    required Duration duracao,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: fundo,
          duration: duracao,
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: corIcone, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: corTexto,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
