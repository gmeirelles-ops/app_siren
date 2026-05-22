import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/audit_log_model.dart';

/// Log de auditoria ISO 9001 — rastreio de alterações no cadastro de produtos.
abstract final class AuditService {
  static const String colecaoAuditoria = 'Auditoria_Logs';
  static const String plataformaPadrao = 'App Diponto Tablet';

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Registra evento no Firestore. Falhas são isoladas (não propagam exceção).
  static Future<void> registrarLog(String acao, String nomeUsuario) async {
    try {
      await _firestore.collection(colecaoAuditoria).add({
        'acao': acao.trim(),
        'usuario': nomeUsuario.trim().isEmpty ? 'Gestor' : nomeUsuario.trim(),
        'data_hora': FieldValue.serverTimestamp(),
        'plataforma': plataformaPadrao,
      });
    } catch (e, stack) {
      debugPrint(
        '[AuditService] Falha ao registrar log (cadastro não foi afetado): $e',
      );
      debugPrint('$stack');
    }
  }

  /// Stream somente leitura — logs mais recentes primeiro.
  static Stream<List<AuditLogModel>> streamLogs({int limite = 150}) {
    return _firestore
        .collection(colecaoAuditoria)
        .orderBy('data_hora', descending: true)
        .limit(limite)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
              .map(AuditLogModel.fromFirestore)
              .toList(),
        );
  }
}
