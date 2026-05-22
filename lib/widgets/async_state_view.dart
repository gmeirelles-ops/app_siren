import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Indicadores padronizados para Stream/Future builders em produção.
abstract final class AsyncStateView {
  static Widget loading({EdgeInsetsGeometry? padding}) {
    return Padding(
      padding: padding ?? const EdgeInsets.all(24),
      child: const Center(
        child: CircularProgressIndicator(color: Colors.amber),
      ),
    );
  }

  static Widget error({
    required String message,
    VoidCallback? onRetry,
    EdgeInsetsGeometry? padding,
  }) {
    return Padding(
      padding: padding ?? const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
                style: FilledButton.styleFrom(
                  backgroundColor: kDipontoAmber,
                  foregroundColor: kDipontoNavy,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
