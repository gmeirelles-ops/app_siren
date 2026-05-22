import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Contador de sirenes restantes e progresso da OP.
class LiveTestOpCounterCard extends StatelessWidget {
  const LiveTestOpCounterCard({
    super.key,
    required this.sirenesRestantes,
    required this.numeroOp,
    required this.progressoOp,
    this.corDestaque = kDipontoAmber,
  });

  final int sirenesRestantes;
  final String numeroOp;
  final double progressoOp;
  final Color corDestaque;

  static const Color _cardEscuro = Color(0xFF1E293B);
  static const Color _progressoFundo = Color(0xFF334155);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        color: _cardEscuro,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$sirenesRestantes',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.bold,
                  color: corDestaque,
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sirenes restantes para concluir a OP $numeroOp',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progressoOp,
                  minHeight: 10,
                  backgroundColor: _progressoFundo,
                  color: corDestaque,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${(progressoOp * 100).round()}% da OP concluída',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
