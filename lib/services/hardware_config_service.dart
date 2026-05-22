import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/hardware_config_model.dart';

/// Persistência das configurações IIoT em `Configuracoes_Globais/Hardware`.
class HardwareConfigService {
  HardwareConfigService._();

  static final HardwareConfigService instance = HardwareConfigService._();

  static const String colecao = 'Configuracoes_Globais';
  static const String documento = 'Hardware';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  HardwareConfigModel _cache = const HardwareConfigModel();
  bool _inicializado = false;

  HardwareConfigModel get configAtual => _cache;

  DocumentReference<Map<String, dynamic>> get _ref =>
      _firestore.collection(colecao).doc(documento);

  /// Carrega do Firestore (com cache em memória para [PrinterService] e MQTT).
  Future<HardwareConfigModel> carregar({bool forcarRede = false}) async {
    if (!forcarRede && _inicializado) {
      return _cache;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _ref.get();
      _cache = HardwareConfigModel.fromMap(snap.data());
      _inicializado = true;
      return _cache;
    } catch (e, stack) {
      debugPrint('[HardwareConfigService] Falha ao carregar: $e');
      debugPrint('$stack');
      return _cache;
    }
  }

  Stream<HardwareConfigModel> streamConfiguracoes() {
    return _ref.snapshots().map((DocumentSnapshot<Map<String, dynamic>> snap) {
      _cache = HardwareConfigModel.fromMap(snap.data());
      return _cache;
    });
  }

  /// Grava todas as abas no documento único da bancada.
  Future<void> salvar(HardwareConfigModel config) async {
    await _ref.set(
      {
        ...config.toMap(),
        'atualizado_em': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    _cache = config;
    _inicializado = true;
  }
}
