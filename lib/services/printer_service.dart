import 'package:flutter/foundation.dart';

import 'hardware_config_service.dart';

/// Envio de etiquetas para impressora Argox (protocolo PPLA) via TCP/IP.
///
/// Enquanto o IP da bancada não é definido, o payload é simulado no console.
class PrinterService {
  PrinterService._();

  static final PrinterService instance = PrinterService._();

  static const String _stx = '\x02';

  /// Handshake TCP com a Argox (IP/porta em [HardwareConfigService]).
  Future<bool> conectarImpressora() async {
    final config = await HardwareConfigService.instance.carregar();
    final String ip = config.impressoraIp.trim();
    final int porta = config.impressoraPortaTcp;

    if (ip.isEmpty) {
      debugPrint('[PrinterService] IP da impressora não configurado.');
      return false;
    }

    debugPrint('[PrinterService] Conectando $ip:$porta (mock TCP/IP)…');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    debugPrint('[PrinterService] Conexão simulada com sucesso.');
    return true;
  }

  /// Monta o payload PPLA com Code 128 e texto de aprovação QA.
  String montarPayloadPpla(String serialGenerated) {
    return '${_stx}L\n'
        '191100401000050$serialGenerated\n'
        '121100000000050QA APROVADO\n'
        'Q0001\n'
        'E\n';
  }

  /// Envia etiqueta para a impressora (mock: [debugPrint] do payload).
  Future<void> imprimirEtiqueta(String serialGenerated) async {
    final bool conectado = await conectarImpressora();
    if (!conectado) {
      throw StateError('Não foi possível conectar à impressora Argox.');
    }

    final String payload = montarPayloadPpla(serialGenerated);
    debugPrint('[PrinterService] Serial: $serialGenerated');
    debugPrint('[PrinterService] Payload PPLA enviado (simulado):\n$payload');

    final config = HardwareConfigService.instance.configAtual;
    // TODO: Socket.connect(config.impressoraIp, config.impressoraPortaTcp).
    debugPrint(
      '[PrinterService] Destino: ${config.impressoraIp}:${config.impressoraPortaTcp}',
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));
    debugPrint('[PrinterService] Impressão concluída (mock).');
  }
}
