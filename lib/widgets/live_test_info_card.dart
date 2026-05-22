import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Card de contexto do ciclo (modelo, OP, operador).
class LiveTestInfoCard extends StatelessWidget {
  const LiveTestInfoCard({
    super.key,
    required this.titulo,
    required this.subtitulo,
  });

  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: kDipontoAmber.withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: kDipontoNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              style: TextStyle(color: kDipontoNavy.withValues(alpha: 0.8)),
            ),
          ],
        ),
      ),
    );
  }
}
