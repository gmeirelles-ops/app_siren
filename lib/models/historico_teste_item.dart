import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/teste_validator.dart';
import 'teste_result_model.dart';

/// Linha de rastreabilidade exibida nos relatórios.
class HistoricoTesteItem {
  const HistoricoTesteItem({
    required this.id,
    required this.dataHora,
    required this.operador,
    required this.numeroOp,
    required this.idModelo,
    required this.correnteLida,
    required this.potenciaLida,
    required this.status,
    required this.aprovado,
    this.tempoTesteSegundos,
  });

  final String id;
  final DateTime dataHora;
  final String operador;
  final String numeroOp;
  final String idModelo;
  final int correnteLida;
  final int potenciaLida;
  final String status;
  final bool aprovado;
  final int? tempoTesteSegundos;

  String get rotuloStatus =>
      aprovado ? 'Aprovado' : TesteValidator.rotuloStatus(status);

  factory HistoricoTesteItem.fromFirestore(
    String docId,
    Map<String, dynamic> data,
  ) {
    final String status = data['status'] as String? ??
        (data['resultado'] as String? ?? '');
    final bool aprovado = data['resultado'] != null
        ? (data['resultado'] as String)
            .toLowerCase()
            .contains('aprovado') &&
            !(data['resultado'] as String)
                .toLowerCase()
                .contains('reprovado')
        : TesteValidator.isAprovado(status);

    return HistoricoTesteItem(
      id: docId,
      dataHora: _parseData(data['data_hora']),
      operador: data['id_operador'] as String? ?? '—',
      numeroOp: data['numero_op'] as String? ??
          data['lote'] as String? ??
          '—',
      idModelo: data['id_modelo'] as String? ?? '—',
      correnteLida: _asInt(data['corrente_lida']),
      potenciaLida: _asInt(data['potencia_lida']),
      status: status.isNotEmpty ? status : TesteStatus.reprovadoSubcorrente,
      aprovado: aprovado,
      tempoTesteSegundos: _asIntNullable(data['tempo_teste_segundos']),
    );
  }

  static DateTime _parseData(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return 0;
  }

  static int? _asIntNullable(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.round();
    return null;
  }
}
