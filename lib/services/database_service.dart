import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../config/firebase_config.dart';
import '../models/historico_teste_item.dart';
import '../models/op_resumo_model.dart';
import '../models/operador_model.dart';
import '../models/sirene_model.dart';
import '../models/teste_result_model.dart';
import '../utils/scale_utils.dart';
import '../utils/teste_validator.dart';
import 'connectivity_service.dart';

/// Singleton: Realtime Database (teste live) + Firestore (histórico) + Hive (offline).
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  factory DatabaseService() => instance;

  static const String boxHistoricoPendentes = 'historico_pendentes';
  static const String colecaoModelos = 'Modelos_Sirenes';
  static const String colecaoOperadores = 'Operadores';
  static const String colecaoHistorico = 'Historico_Testes';
  static const String colecaoOps = 'Ordens_Producao';
  static const String subcolecaoTestesOp = 'testes';
  static const String noTesteAtual = 'teste_atual';

  FirebaseDatabase? _database;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Deve ser chamado após [Firebase.initializeApp] no `main.dart`.
  void inicializarRealtimeDatabase() {
    _database = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: FirebaseConfig.databaseUrl,
    );
  }

  FirebaseDatabase get _rtdb {
    final FirebaseDatabase? db = _database;
    if (db == null) {
      throw StateError(
        'Realtime Database não inicializado. Chame inicializarRealtimeDatabase().',
      );
    }
    return db;
  }

  DatabaseReference get _refTesteAtual => _rtdb.ref(noTesteAtual);

  /// Reinicia o ciclo na bancada (handshake pós-teste).
  Future<void> definirStatusTesteAtual(String status) async {
    await _refTesteAtual.update({'status': status});
  }

  Future<void> resetarTesteAtualAguardando() =>
      definirStatusTesteAtual('AGUARDANDO');

  /// Escreve em `teste_atual/tempo_teste` o tempo do relé SSR (segundos).
  Future<void> definirTempoTeste(int segundos) async {
    await _refTesteAtual.update({'tempo_teste': segundos});
  }

  /// Alias legado — delega para [definirTempoTeste].
  Future<void> definirTempoAcionamento(int segundos) =>
      definirTempoTeste(segundos);

  /// Stream em tempo real da coleção [colecaoOperadores].
  Stream<List<OperadorModel>> streamOperadores() {
    return _firestore.collection(colecaoOperadores).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        final List<OperadorModel> lista = snap.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                  OperadorModel(
                id: doc.id,
                nome: doc.data()['nome'] as String? ?? '',
              ),
            )
            .where((OperadorModel o) => o.nome.trim().isNotEmpty)
            .toList();
        lista.sort(
          (OperadorModel a, OperadorModel b) =>
              a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
        );
        return lista;
      },
    );
  }

  /// Stream em tempo real da coleção [colecaoModelos].
  Stream<List<SireneModel>> streamModelos() {
    return _firestore.collection(colecaoModelos).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        final List<SireneModel> lista = snap.docs
            .map(
              (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                  SireneModel.fromMap(doc.data(), docId: doc.id),
            )
            .where((SireneModel m) => m.nome.trim().isNotEmpty)
            .toList();
        lista.sort(
          (SireneModel a, SireneModel b) =>
              a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
        );
        return lista;
      },
    );
  }

  /// Lista operadores cadastrados.
  Future<List<OperadorModel>> listarOperadores() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _firestore.collection(colecaoOperadores).get();
    final List<OperadorModel> lista = snap.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) => OperadorModel(
            id: doc.id,
            nome: doc.data()['nome'] as String? ?? '',
          ),
        )
        .where((OperadorModel o) => o.nome.trim().isNotEmpty)
        .toList();
    lista.sort(
      (OperadorModel a, OperadorModel b) =>
          a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
    );
    return lista;
  }

  /// Cadastra operador na coleção [colecaoOperadores].
  Future<String> cadastrarOperador(String nome) async {
    final DocumentReference<Map<String, dynamic>> doc =
        await _firestore.collection(colecaoOperadores).add({
      'nome': nome.trim(),
      'criado_em': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Cadastra ou atualiza modelo de sirene.
  ///
  /// Retorna o ID do documento e se foi criação (`foiCriacao`) ou atualização.
  Future<({String id, bool foiCriacao})> cadastrarModelo(
    SireneModel modelo,
  ) async {
    final String id = modelo.idModelo.isNotEmpty
        ? modelo.idModelo
        : _slugId(modelo.nome);
    final DocumentReference<Map<String, dynamic>> ref =
        _firestore.collection(colecaoModelos).doc(id);
    final bool foiCriacao = !(await ref.get()).exists;

    final SireneModel modeloComId = SireneModel(
      idModelo: id,
      nome: modelo.nome,
      codigoProduto: modelo.codigoProduto,
      potenciaMin: modelo.potenciaMin,
      potenciaMax: modelo.potenciaMax,
      tempoTesteSegundos: modelo.tempoTesteSegundos,
    );
    await ref.set(modeloComId.toMap());
    return (id: id, foiCriacao: foiCriacao);
  }

  String _slugId(String texto) {
    return texto
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  /// OPs únicas — coleção [colecaoOps] + legado [colecaoHistorico].
  Future<List<OpResumo>> listarOpsAgrupadas({int limiteHistorico = 500}) async {
    final Map<String, OpResumo> mapa = {};

    try {
      final QuerySnapshot<Map<String, dynamic>> snapOps =
          await _firestore.collection(colecaoOps).get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snapOps.docs) {
        final Map<String, dynamic> data = doc.data();
        final String numeroOp =
            data['numero_op'] as String? ?? doc.id.replaceAll('_', ' ');
        final int total = data['total_testes'] as int? ?? 0;
        final DateTime dataRef = _parseTimestamp(
          data['ultima_atualizacao'] ?? data['data_hora'],
        );
        mapa[numeroOp] = OpResumo(
          numeroOp: numeroOp,
          totalTestes: total,
          dataMaisRecente: dataRef,
        );
      }
    } catch (e) {
      debugPrint('listarOpsAgrupadas colecaoOps: $e');
    }

    if (mapa.isEmpty) {
      final List<HistoricoTesteItem> itens =
          await listarHistoricoTestes(limite: limiteHistorico);
      final Map<String, List<HistoricoTesteItem>> porOp = {};
      for (final HistoricoTesteItem item in itens) {
        final String op = item.numeroOp.trim().isEmpty ? '—' : item.numeroOp;
        porOp.putIfAbsent(op, () => []).add(item);
      }
      for (final MapEntry<String, List<HistoricoTesteItem>> e in porOp.entries) {
        final List<DateTime> datas =
            e.value.map((HistoricoTesteItem i) => i.dataHora).toList()..sort();
        mapa[e.key] = OpResumo(
          numeroOp: e.key,
          totalTestes: e.value.length,
          dataMaisRecente: datas.last,
        );
      }
    }

    final List<OpResumo> resumos = mapa.values.toList()
      ..sort(
        (OpResumo a, OpResumo b) =>
            b.dataMaisRecente.compareTo(a.dataMaisRecente),
      );
    return resumos;
  }

  /// Testes da subcoleção `Ordens_Producao/{op}/testes`.
  Future<List<HistoricoTesteItem>> listarTestesDaOp(String numeroOp) async {
    final String opDocId = _slugId(numeroOp);
    final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
        .collection(colecaoOps)
        .doc(opDocId)
        .collection(subcolecaoTestesOp)
        .orderBy('data_hora', descending: true)
        .get();

    if (snap.docs.isNotEmpty) {
      return snap.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                HistoricoTesteItem.fromFirestore(doc.id, doc.data()),
          )
          .toList();
    }

    final List<HistoricoTesteItem> todos =
        await listarHistoricoTestes(limite: 1000);
    return todos.where((HistoricoTesteItem i) => i.numeroOp == numeroOp).toList();
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  /// Histórico de rastreabilidade (mais recentes primeiro).
  Future<List<HistoricoTesteItem>> listarHistoricoTestes({int limite = 300}) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
        .collection(colecaoHistorico)
        .orderBy('data_hora', descending: true)
        .limit(limite)
        .get();

    return snap.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              HistoricoTesteItem.fromFirestore(doc.id, doc.data()),
        )
        .toList();
  }

  /// Testes realizados no dia corrente (produtividade diária).
  Future<List<TesteResult>> listarTestesDoDiaAtual() async {
    final DateTime agora = DateTime.now();
    final DateTime inicioDia =
        DateTime(agora.year, agora.month, agora.day);
    final DateTime fimDia = inicioDia.add(const Duration(days: 1));

    final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
        .collection(colecaoHistorico)
        .where(
          'data_hora',
          isGreaterThanOrEqualTo: Timestamp.fromDate(inicioDia),
        )
        .where(
          'data_hora',
          isLessThan: Timestamp.fromDate(fimDia),
        )
        .get();

    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
      final Map<String, dynamic> data = doc.data();
      data['data_hora'] = data['data_hora'];
      return TesteResult.fromMap(data);
    }).toList();
  }

  /// Ranking: quantidade de testes por operador no dia.
  Future<Map<String, int>> rankingProdutividadeDiaria() async {
    final List<TesteResult> testes = await listarTestesDoDiaAtual();
    final Map<String, int> contagem = {};
    for (final TesteResult t in testes) {
      final String op = t.idOperador.trim().isEmpty ? 'Sem operador' : t.idOperador;
      contagem[op] = (contagem[op] ?? 0) + 1;
    }
    final List<MapEntry<String, int>> ordenado = contagem.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) =>
          b.value.compareTo(a.value));
    return Map<String, int>.fromEntries(ordenado);
  }

  /// Escuta o nó `/teste_atual` (payload com inteiros brutos do ESP32).
  Stream<Map<String, dynamic>?> escutarTesteAtual() {
    return _refTesteAtual.onValue.map((DatabaseEvent event) {
      final Object? valor = event.snapshot.value;
      if (valor == null) return null;
      if (valor is! Map) return null;
      return Map<String, dynamic>.from(
        valor.map(
          (dynamic key, dynamic value) => MapEntry(key.toString(), value),
        ),
      );
    });
  }

  /// Quantidade de testes pendentes no cache Hive.
  int contarPendentes() {
    final Box<dynamic> box = Hive.box<dynamic>(boxHistoricoPendentes);
    return box.length;
  }

  /// Injeta 3 modelos de teste na coleção [colecaoModelos] (Opção 2 – dev).
  Future<void> injetarModelosTeste() async {
    final List<({String id, SireneModel modelo})> modelos = [
      (
        id: 'sirene_rotativa_110v',
        modelo: const SireneModel(
          idModelo: 'sirene_rotativa_110v',
          nome: 'Sirene Rotativa 110V',
          codigoProduto: '080',
          potenciaMin: 15.0,
          potenciaMax: 40.0,
          tempoTesteSegundos: 8,
        ),
      ),
      (
        id: 'sirene_industrial_220v',
        modelo: const SireneModel(
          idModelo: 'sirene_industrial_220v',
          nome: 'Sirene Industrial 220V',
          codigoProduto: '081',
          potenciaMin: 18.0,
          potenciaMax: 45.0,
          tempoTesteSegundos: 10,
        ),
      ),
      (
        id: 'sirene_eletronica_max',
        modelo: const SireneModel(
          idModelo: 'sirene_eletronica_max',
          nome: 'Sirene Eletrônica Max',
          codigoProduto: '082',
          potenciaMin: 5.0,
          potenciaMax: 15.0,
          tempoTesteSegundos: 5,
        ),
      ),
    ];

    final WriteBatch batch = _firestore.batch();
    for (final ({String id, SireneModel modelo}) item in modelos) {
      batch.set(
        _firestore.collection(colecaoModelos).doc(item.id),
        item.modelo.toMap(),
      );
    }
    await batch.commit();
  }

  /// Lista modelos de sirene cadastrados no Firestore.
  Future<List<SireneModel>> listarModelos() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
        .collection(colecaoModelos)
        .get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
      return SireneModel.fromMap(doc.data(), docId: doc.id);
    }).toList();
  }

  /// Salva no Firestore; em falha (ex.: offline), persiste no Hive.
  Future<void> salvarTeste(TesteResult result) async {
    final bool online = await ConnectivityService.instance.hasConnection;
    if (!online) {
      await _salvarNoCache(result);
      return;
    }

    try {
      await _salvarNoFirestore(result);
      await _salvarTesteNaSubcolecaoOp(result);
    } catch (e, st) {
      debugPrint('salvarTeste Firestore falhou: $e\n$st');
      await _salvarNoCache(result);
    }
  }

  Future<void> _salvarNoFirestore(TesteResult result) async {
    await _firestore.collection(colecaoHistorico).add(_mapFirestore(result));
  }

  /// Rastreabilidade por OP — subcoleção `testes` dentro de [colecaoOps].
  Future<void> _salvarTesteNaSubcolecaoOp(TesteResult result) async {
    final String opDocId = _slugId(result.numeroOp);
    final DocumentReference<Map<String, dynamic>> opRef =
        _firestore.collection(colecaoOps).doc(opDocId);

    await opRef.set(
      {
        'numero_op': result.numeroOp,
        'ultima_atualizacao': FieldValue.serverTimestamp(),
        'total_testes': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    await opRef.collection(subcolecaoTestesOp).add(_mapFirestore(result));
  }

  Map<String, dynamic> _mapFirestore(TesteResult result) {
    final bool aprovado = TesteValidator.isAprovado(result.status);
    return {
      'data_hora': Timestamp.fromDate(result.dataHora),
      'id_operador': result.idOperador,
      'id_modelo': result.idModelo,
      'numero_op': result.numeroOp,
      'corrente_lida': result.correnteLida,
      'potencia_lida': result.potenciaLida,
      'status': result.status,
      'resultado': aprovado ? 'Aprovado' : 'Reprovado',
      'motivo_reprovacao': TesteValidator.motivoReprovacao(result.status),
      if (result.tempoTesteSegundos != null)
        'tempo_teste_segundos': result.tempoTesteSegundos,
      'potencia_lida_w': ScaleUtils.paraDecimal(result.potenciaLida),
      'is_synced': true,
    };
  }

  Future<void> _salvarNoCache(TesteResult result) async {
    final Box<dynamic> box = Hive.box<dynamic>(boxHistoricoPendentes);
    final Map<String, dynamic> map = result.toMap()
      ..['is_synced'] = false;
    await box.add(map);
  }

  /// Descarrega registros pendentes do Hive para o Firestore.
  Future<int> sincronizarPendentes() async {
    if (!await ConnectivityService.instance.hasConnection) return 0;

    final Box<dynamic> box = Hive.box<dynamic>(boxHistoricoPendentes);
    int sincronizados = 0;

    final List<dynamic> keys = box.keys.toList();
    for (final dynamic key in keys) {
      final dynamic raw = box.get(key);
      if (raw is! Map) continue;

      final Map<String, dynamic> map = Map<String, dynamic>.from(
        raw.map(
          (dynamic k, dynamic v) => MapEntry(k.toString(), v),
        ),
      );
      final TesteResult result = TesteResult.fromMap(map);

      try {
        await _salvarNoFirestore(result);
        await box.delete(key);
        sincronizados++;
      } catch (e) {
        debugPrint('sincronizarPendentes falhou key=$key: $e');
      }
    }
    return sincronizados;
  }

  /// Contagem para o dashboard (Firestore + pendentes locais).
  Future<({int aprovados, int reprovados})> contarAprovacaoReprovacao() async {
    int aprovados = 0;
    int reprovados = 0;

    void contarStatus(String status) {
      if (TesteValidator.isAprovado(status)) {
        aprovados++;
      } else {
        reprovados++;
      }
    }

    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _firestore
          .collection(colecaoHistorico)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
        final Map<String, dynamic> data = doc.data();
        final String status = _extrairStatus(data);
        contarStatus(status);
      }
    } catch (e) {
      debugPrint('contarAprovacaoReprovacao Firestore: $e');
    }

    final Box<dynamic> box = Hive.box<dynamic>(boxHistoricoPendentes);
    for (final dynamic key in box.keys) {
      final dynamic raw = box.get(key);
      if (raw is Map) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(
          raw.map(
            (dynamic k, dynamic v) => MapEntry(k.toString(), v),
          ),
        );
        contarStatus(_extrairStatus(map));
      }
    }

    return (aprovados: aprovados, reprovados: reprovados);
  }

  String _extrairStatus(Map<String, dynamic> data) {
    final String? status = data['status'] as String?;
    if (status != null && status.isNotEmpty) return status;
    final String? resultado = data['resultado'] as String?;
    if (resultado != null &&
        resultado.toLowerCase().contains('aprovado') &&
        !resultado.toLowerCase().contains('reprovado')) {
      return TesteStatus.aprovado;
    }
    return TesteStatus.reprovadoSubcorrente;
  }
}
