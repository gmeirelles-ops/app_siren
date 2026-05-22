import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';

/// Card de medição em tempo real (potência / faixa nominal).
class LiveTestMeasurementCard extends StatelessWidget {
  const LiveTestMeasurementCard({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.faixa,
    required this.icon,
  });

  final String rotulo;
  final String valor;
  final String faixa;
  final IconData icon;

  static const Color _cardEscuro = Color(0xFF1E293B);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _cardEscuro,
      child: ListTile(
        leading: Icon(icon, color: kDipontoAmber, size: 32),
        title: Text(rotulo, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          'Faixa: $faixa',
          style: const TextStyle(color: IndustrialTheme.textoSecundario),
        ),
        trailing: Text(
          valor,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: kDipontoAmber,
          ),
        ),
      ),
    );
  }
}
