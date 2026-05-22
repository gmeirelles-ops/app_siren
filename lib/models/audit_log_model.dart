import 'package:cloud_firestore/cloud_firestore.dart';

/// Registro imutável do trail de auditoria ISO (coleção `Auditoria_Logs`).
class AuditLogModel {
  const AuditLogModel({
    required this.id,
    required this.acao,
    required this.usuario,
    required this.plataforma,
    this.dataHora,
  });

  final String id;
  final String acao;
  final String usuario;
  final String plataforma;
  final DateTime? dataHora;

  factory AuditLogModel.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> data = doc.data();
    final Timestamp? ts = data['data_hora'] as Timestamp?;
    return AuditLogModel(
      id: doc.id,
      acao: data['acao'] as String? ?? '',
      usuario: data['usuario'] as String? ?? '—',
      plataforma: data['plataforma'] as String? ?? '',
      dataHora: ts?.toDate(),
    );
  }
}
