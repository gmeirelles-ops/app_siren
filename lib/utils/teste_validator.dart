import '../models/sirene_model.dart';
import '../models/teste_result_model.dart';
import 'scale_utils.dart';

/// Avalia leitura de potência (bruta ESP32) contra os limites do modelo.
abstract final class TesteValidator {
  static String avaliar({
    required SireneModel modelo,
    required int potenciaLida,
    String? statusEsp,
  }) {
    if (statusEsp == 'ERRO_SENSOR') {
      return TesteStatus.erroSensor;
    }

    final double potenciaW = ScaleUtils.paraDecimal(potenciaLida);

    if (potenciaLida == 0) {
      return TesteStatus.reprovadoCircuitoAberto;
    }
    if (potenciaW < modelo.potenciaMin) {
      return TesteStatus.reprovadoSubpotencia;
    }
    if (potenciaW > modelo.potenciaMax) {
      return TesteStatus.reprovadoSobrepotencia;
    }
    return TesteStatus.aprovado;
  }

  static bool isAprovado(String status) => status == TesteStatus.aprovado;

  static String rotuloStatus(String status) {
    switch (status) {
      case TesteStatus.aprovado:
        return 'Aprovado';
      case TesteStatus.reprovadoSobrepotencia:
        return 'Reprovado – Sobrepotência';
      case TesteStatus.reprovadoSubpotencia:
        return 'Reprovado – Subpotência';
      case TesteStatus.reprovadoCircuitoAberto:
        return 'Reprovado – Sem leitura de potência';
      case TesteStatus.erroSensor:
        return 'Erro no sensor PZEM';
      default:
        return status;
    }
  }

  static String motivoReprovacao(String status) {
    if (isAprovado(status)) return '';
    return rotuloStatus(status);
  }
}
