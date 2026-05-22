/// Modelo de sirene (`Modelos_Sirenes` no Firestore).
///
/// Limites de potência em Watts (W). Leitura do ESP32 continua em escala bruta (/100).
class SireneModel {
  const SireneModel({
    this.idModelo = '',
    required this.nome,
    required this.potenciaMin,
    required this.potenciaMax,
    required this.tempoTesteSegundos,
  });

  /// ID do documento Firestore (opcional na criação).
  final String idModelo;
  final String nome;
  final double potenciaMin;
  final double potenciaMax;
  final int tempoTesteSegundos;

  factory SireneModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return SireneModel(
      idModelo: docId ?? map['id_modelo'] as String? ?? '',
      nome: map['nome_modelo'] as String? ?? map['nome'] as String? ?? '',
      potenciaMin: _asPotenciaW(
        map['potencia_min_w'] ?? map['potenciaMin'] ?? map['potencia_minima_w'],
      ),
      potenciaMax: _asPotenciaW(
        map['potencia_max_w'] ?? map['potenciaMax'] ?? map['potencia_maxima_w'],
      ),
      tempoTesteSegundos: _asInt(
        map['tempo_teste_segundos'] ?? map['tempoTesteSegundos'],
        fallback: 5,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        if (idModelo.isNotEmpty) 'id_modelo': idModelo,
        'nome_modelo': nome,
        'potencia_min_w': potenciaMin,
        'potencia_max_w': potenciaMax,
        'tempo_teste_segundos': tempoTesteSegundos,
      };

  /// Converte leitura legada (inteiro ×100) ou valor em Watts.
  static double _asPotenciaW(dynamic value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) {
      return value >= 1000 ? value / 100 : value.toDouble();
    }
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  static int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.round();
    return fallback;
  }
}
