/// Modelo de sirene (`Modelos_Sirenes` no Firestore).
///
/// Limites de potência em Watts (W). Leitura do ESP32 continua em escala bruta (/100).
class SireneModel {
  const SireneModel({
    this.idModelo = '',
    required this.nome,
    required this.codigoProduto,
    required this.potenciaMin,
    required this.potenciaMax,
    required this.tempoTesteSegundos,
  });

  /// ID do documento Firestore (opcional na criação).
  final String idModelo;
  final String nome;

  /// Código do produto para serialização (3 dígitos, ex: "080").
  final String codigoProduto;
  final double potenciaMin;
  final double potenciaMax;
  final int tempoTesteSegundos;

  factory SireneModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return SireneModel(
      idModelo: docId ?? map['id_modelo'] as String? ?? '',
      nome: map['nome_modelo'] as String? ?? map['nome'] as String? ?? '',
      codigoProduto: _normalizarCodigoProduto(
        map['codigo_produto'] ?? map['codigoProduto'],
      ),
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

  static String _normalizarCodigoProduto(dynamic value) {
    final String bruto = value?.toString().trim() ?? '';
    if (bruto.isEmpty) return '080';
    final String apenasDigitos = bruto.replaceAll(RegExp(r'[^0-9]'), '');
    if (apenasDigitos.isEmpty) return '080';
    final String codigo = apenasDigitos.padLeft(3, '0');
    return codigo.length > 3
        ? codigo.substring(codigo.length - 3)
        : codigo;
  }

  Map<String, dynamic> toMap() => {
        if (idModelo.isNotEmpty) 'id_modelo': idModelo,
        'nome_modelo': nome,
        'codigo_produto': codigoProduto,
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SireneModel) return false;
    if (idModelo.isNotEmpty && other.idModelo.isNotEmpty) {
      return idModelo == other.idModelo;
    }
    return nome == other.nome &&
        codigoProduto == other.codigoProduto &&
        potenciaMin == other.potenciaMin &&
        potenciaMax == other.potenciaMax &&
        tempoTesteSegundos == other.tempoTesteSegundos;
  }

  @override
  int get hashCode => idModelo.isNotEmpty
      ? idModelo.hashCode
      : Object.hash(
          nome,
          codigoProduto,
          potenciaMin,
          potenciaMax,
          tempoTesteSegundos,
        );
}
