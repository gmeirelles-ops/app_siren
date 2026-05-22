import 'package:flutter/material.dart';

import '../models/teste_result_model.dart';
import '../utils/teste_validator.dart';

/// Card de diagnóstico / status do ciclo na bancada.
class LiveTestStatusCard extends StatelessWidget {
  const LiveTestStatusCard({
    super.key,
    required this.statusEsp,
    required this.cicloFinalizado,
    required this.statusAvaliado,
    required this.aprovado,
    required this.exibirFalha,
    this.mensagemFalha,
  });

  final String statusEsp;
  final bool cicloFinalizado;
  final String? statusAvaliado;
  final bool aprovado;
  final bool exibirFalha;
  final String? mensagemFalha;

  @override
  Widget build(BuildContext context) {
    final _EstiloStatus estilo = _resolverEstilo();

    return Card(
      color: estilo.corFundo,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status ESP: $statusEsp',
              style: TextStyle(color: estilo.corTexto.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 8),
            Text(
              estilo.mensagem,
              style: TextStyle(
                color: estilo.corTexto,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _EstiloStatus _resolverEstilo() {
    if (exibirFalha) {
      return _EstiloStatus(
        corFundo: Colors.red.shade900,
        corTexto: Colors.white,
        mensagem: mensagemFalha ?? 'Reprovado',
      );
    }
    if (!cicloFinalizado) {
      return const _EstiloStatus(
        corFundo: Color(0xFF1E3A5F),
        corTexto: Colors.lightBlueAccent,
        mensagem: 'Aguardando acionamento do botão na bancada…',
      );
    }
    if (statusAvaliado == TesteStatus.erroSensor) {
      return _EstiloStatus(
        corFundo: Colors.orange.shade900,
        corTexto: Colors.orange.shade100,
        mensagem: TesteValidator.rotuloStatus(statusAvaliado!),
      );
    }
    if (aprovado) {
      return _EstiloStatus(
        corFundo: Colors.green.shade900,
        corTexto: Colors.greenAccent,
        mensagem: TesteValidator.rotuloStatus(statusAvaliado!),
      );
    }
    return _EstiloStatus(
      corFundo: Colors.red.shade900,
      corTexto: Colors.redAccent,
      mensagem: TesteValidator.rotuloStatus(statusAvaliado!),
    );
  }
}

class _EstiloStatus {
  const _EstiloStatus({
    required this.corFundo,
    required this.corTexto,
    required this.mensagem,
  });

  final Color corFundo;
  final Color corTexto;
  final String mensagem;
}
