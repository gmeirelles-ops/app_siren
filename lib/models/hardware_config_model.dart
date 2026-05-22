/// Configurações plug-and-play da bancada (rede, nuvem, etiquetas).
class HardwareConfigModel {
  const HardwareConfigModel({
    this.mqttBroker = '',
    this.mqttPorta = 1883,
    this.mqttUsuario = '',
    this.mqttSenha = '',
    this.mqttTopicoBase = 'diponto/bancada1',
    this.impressoraIp = '192.168.1.50',
    this.impressoraPortaTcp = 9100,
    this.wifiSsid = '',
    this.wifiSenha = '',
  });

  final String mqttBroker;
  final int mqttPorta;
  final String mqttUsuario;
  final String mqttSenha;
  final String mqttTopicoBase;

  final String impressoraIp;
  final int impressoraPortaTcp;

  final String wifiSsid;
  final String wifiSenha;

  factory HardwareConfigModel.fromMap(Map<String, dynamic>? map) {
    if (map == null || map.isEmpty) {
      return const HardwareConfigModel();
    }
    return HardwareConfigModel(
      mqttBroker: map['mqtt_broker'] as String? ?? '',
      mqttPorta: _asInt(map['mqtt_porta'], fallback: 1883),
      mqttUsuario: map['mqtt_usuario'] as String? ?? '',
      mqttSenha: map['mqtt_senha'] as String? ?? '',
      mqttTopicoBase:
          map['mqtt_topico_base'] as String? ?? 'diponto/bancada1',
      impressoraIp: map['impressora_ip'] as String? ?? '192.168.1.50',
      impressoraPortaTcp: _asInt(map['impressora_porta_tcp'], fallback: 9100),
      wifiSsid: map['wifi_ssid'] as String? ?? '',
      wifiSenha: map['wifi_senha'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'mqtt_broker': mqttBroker.trim(),
        'mqtt_porta': mqttPorta,
        'mqtt_usuario': mqttUsuario.trim(),
        'mqtt_senha': mqttSenha,
        'mqtt_topico_base': mqttTopicoBase.trim(),
        'impressora_ip': impressoraIp.trim(),
        'impressora_porta_tcp': impressoraPortaTcp,
        'wifi_ssid': wifiSsid.trim(),
        'wifi_senha': wifiSenha,
      };

  String get topicoTelemetriaPotencia => '${mqttTopicoBase.trim()}/potencia';

  static int _asInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
