import 'package:flutter/material.dart';

import '../models/audit_log_model.dart';
import '../services/audit_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import '../widgets/async_state_view.dart';

/// Visualizador somente leitura do log de auditoria (gestor / ISO 9001).
class AuditLogScreen extends StatelessWidget {
  const AuditLogScreen({super.key});

  static String _formatarDataHora(DateTime? data) {
    if (data == null) return 'aguardando servidor…';
    String dois(int n) => n.toString().padLeft(2, '0');
    return '${dois(data.day)}/${dois(data.month)}/${data.year} '
        '${dois(data.hour)}:${dois(data.minute)}:${dois(data.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Icon(Icons.terminal, color: kDipontoAmber.withValues(alpha: 0.9)),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Log de Auditoria',
                  style: TextStyle(
                    color: kDipontoAmber,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade900.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.green.shade700),
                ),
                child: const Text(
                  'READ-ONLY',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Registros imutáveis · ${AuditService.plataformaPadrao}',
            style: const TextStyle(
              color: IndustrialTheme.textoSecundario,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<AuditLogModel>>(
            stream: AuditService.streamLogs(),
            builder: (
              BuildContext context,
              AsyncSnapshot<List<AuditLogModel>> snap,
            ) {
              if (snap.connectionState == ConnectionState.waiting) {
                return AsyncStateView.loading();
              }
              if (snap.hasError) {
                return AsyncStateView.error(
                  message:
                      'Não foi possível carregar o log de auditoria.\n'
                      '${snap.error}',
                );
              }

              final List<AuditLogModel> logs = snap.data ?? [];
              if (logs.isEmpty) {
                return const Center(
                  child: Text(
                    '> Nenhum registro de auditoria ainda.',
                    style: TextStyle(
                      color: IndustrialTheme.textoSecundario,
                      fontFamily: 'monospace',
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                itemCount: logs.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: IndustrialTheme.borda.withValues(alpha: 0.6),
                ),
                itemBuilder: (BuildContext context, int index) {
                  final AuditLogModel log = logs[index];
                  return _linhaLog(log);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _linhaLog(AuditLogModel log) {
    return Container(
      color: IndustrialTheme.card.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: SelectableText.rich(
        TextSpan(
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            height: 1.45,
            color: Color(0xFFE2E8F0),
          ),
          children: [
            TextSpan(
              text: '[${_formatarDataHora(log.dataHora)}] ',
              style: const TextStyle(color: kDipontoAmber),
            ),
            TextSpan(
              text: '${log.usuario} ',
              style: TextStyle(
                color: Colors.cyan.shade200,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(text: '→ ${log.acao}\n'),
            TextSpan(
              text: '  plataforma: ${log.plataforma}',
              style: const TextStyle(
                color: IndustrialTheme.textoSecundario,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
