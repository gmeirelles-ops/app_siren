import 'package:flutter/material.dart';

import '../models/sirene_model.dart';
import '../models/teste_result_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import '../widgets/sync_status_icon.dart';
import '../utils/scale_utils.dart';
import '../utils/teste_validator.dart';

/// Argumentos de navegação para [LiveTestScreen].
class LiveTestArgs {
  const LiveTestArgs({
    required this.nomeOperador,
    required this.modelo,
    required this.numeroOp,
    required this.metaOp,
  });

  final String nomeOperador;
  final SireneModel modelo;
  final String numeroOp;
  final int metaOp;
}

class _FalhaPendente {
  const _FalhaPendente({
    required this.status,
    required this.potencia,
    required this.mensagem,
  });

  final String status;
  final int potencia;
  final String mensagem;
}

/// Teste ao vivo com auto-save e handshake RTDB.
class LiveTestScreen extends StatefulWidget {
  const LiveTestScreen({
    super.key,
    required this.nomeOperador,
    required this.modelo,
    required this.numeroOp,
    required this.metaOp,
  });

  final String nomeOperador;
  final SireneModel modelo;
  final String numeroOp;
  final int metaOp;

  @override
  State<LiveTestScreen> createState() => _LiveTestScreenState();
}

class _LiveTestScreenState extends State<LiveTestScreen> {
  static const Color _cardEscuro = Color(0xFF1E293B);
  static const Color _progressoFundo = Color(0xFF334155);

  final DatabaseService _db = DatabaseService.instance;

  late int _sirenesRestantes;

  bool _isProcessing = false;
  bool _mostrandoSucesso = false;
  bool _dialogOpConcluidaExibido = false;
  _FalhaPendente? _falhaPendente;

  @override
  void initState() {
    super.initState();
    _sirenesRestantes = widget.metaOp;
    _sincronizarTempoAcionamento();
  }

  double get _progressoOp {
    if (widget.metaOp <= 0) return 0;
    return (1 - (_sirenesRestantes / widget.metaOp)).clamp(0.0, 1.0);
  }

  int get _tempoAcionamentoSegundos => widget.modelo.tempoTesteSegundos;

  /// Reforça `teste_atual/tempo_teste` ao abrir a bancada (já enviado na Setup).
  Future<void> _sincronizarTempoAcionamento() async {
    try {
      await _db.definirTempoTeste(_tempoAcionamentoSegundos);
    } catch (_) {
      // Offline ou RTDB indisponível — o ESP pode usar valor em cache.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Teste ao vivo'),
        actions: const [SyncStatusIcon()],
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cardContadorOp(),
              Expanded(
                child: StreamBuilder<Map<String, dynamic>?>(
                  stream: _db.escutarTesteAtual(),
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<Map<String, dynamic>?> snap,
                  ) {
                    if (snap.connectionState == ConnectionState.waiting &&
                        !snap.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: kDipontoAmber),
                      );
                    }
                    if (snap.hasError) {
                      return Center(
                        child: Text(
                          'Erro: ${snap.error}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      );
                    }
                    return _buildConteudo(widget.modelo, snap.data);
                  },
                ),
              ),
            ],
          ),
          if (_mostrandoSucesso) _overlaySucesso(),
        ],
      ),
    );
  }

  Widget _overlaySucesso() {
    return Container(
      color: Colors.green.shade700.withValues(alpha: 0.92),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 96, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'APROVADO',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Salvando e reiniciando ciclo…',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardContadorOp() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        color: _cardEscuro,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$_sirenesRestantes',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.bold,
                  color: kDipontoAmber,
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Sirenes restantes para concluir a OP ${widget.numeroOp}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progressoOp,
                  minHeight: 10,
                  backgroundColor: _progressoFundo,
                  color: kDipontoAmber,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${(_progressoOp * 100).round()}% da OP concluída',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConteudo(SireneModel modelo, Map<String, dynamic>? dados) {
    final String statusEsp = dados?['status']?.toString() ?? '—';
    final int potencia = _asInt(dados?['potencia_lida']);

    final bool cicloFinalizado =
        statusEsp == 'CONCLUIDO' || statusEsp == 'ERRO_SENSOR';

    if (cicloFinalizado &&
        !_isProcessing &&
        !_mostrandoSucesso &&
        _falhaPendente == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _processarConclusao(dados, modelo);
      });
    }

    final String? statusAvaliado = _falhaPendente?.status ??
        (cicloFinalizado
            ? TesteValidator.avaliar(
                modelo: modelo,
                potenciaLida: potencia,
                statusEsp: statusEsp,
              )
            : null);

    final bool aprovado = statusAvaliado != null &&
        TesteValidator.isAprovado(statusAvaliado);

    final bool exibirFalha = _falhaPendente != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _infoCard(
            titulo: modelo.nome,
            subtitulo:
                'OP: ${widget.numeroOp} · Operador: ${widget.nomeOperador}\n'
                'Relé SSR: $_tempoAcionamentoSegundos s',
          ),
          const SizedBox(height: 16),
          _medicaoCard(
            rotulo: 'Potência',
            valor: ScaleUtils.formatarWatts(potencia),
            faixa:
                '${ScaleUtils.formatarWattsValor(modelo.potenciaMin)} – '
                '${ScaleUtils.formatarWattsValor(modelo.potenciaMax)}',
            icon: Icons.power,
          ),
          const SizedBox(height: 16),
          _statusCard(
            statusEsp: statusEsp,
            cicloFinalizado: cicloFinalizado || exibirFalha,
            statusAvaliado: statusAvaliado,
            aprovado: aprovado && !exibirFalha,
            exibirFalha: exibirFalha,
            mensagemFalha: _falhaPendente?.mensagem,
          ),
          if (exibirFalha) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isProcessing ? null : _registrarFalhaEResetar,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.error_outline),
              label: const Text('Registrar Falha e Resetar'),
            ),
          ],
          if (_isProcessing && !exibirFalha && !_mostrandoSucesso)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(
                child: CircularProgressIndicator(color: kDipontoAmber),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _processarConclusao(
    Map<String, dynamic>? dados,
    SireneModel modelo,
  ) async {
    if (!mounted || _isProcessing || _falhaPendente != null) return;

    final String statusEsp = dados?['status']?.toString() ?? '';
    if (statusEsp != 'CONCLUIDO' && statusEsp != 'ERRO_SENSOR') return;

    setState(() => _isProcessing = true);

    final int potencia = _asInt(dados?['potencia_lida']);
    final String statusAvaliado = TesteValidator.avaliar(
      modelo: modelo,
      potenciaLida: potencia,
      statusEsp: statusEsp,
    );
    final bool aprovado = TesteValidator.isAprovado(statusAvaliado);

    try {
      if (aprovado) {
        await _persistirResultado(statusAvaliado, potencia);
        if (!mounted) return;

        setState(() {
          _sirenesRestantes--;
          _mostrandoSucesso = true;
        });

        await Future.delayed(
          Duration(seconds: _tempoAcionamentoSegundos),
        );
        if (!mounted) return;

        await _db.resetarTesteAtualAguardando();
        if (!mounted) return;

        setState(() => _mostrandoSucesso = false);

        if (_sirenesRestantes <= 0 && !_dialogOpConcluidaExibido) {
          _dialogOpConcluidaExibido = true;
          await _exibirDialogOpConcluida();
          return;
        }
      } else {
        setState(() {
          _falhaPendente = _FalhaPendente(
            status: statusAvaliado,
            potencia: potencia,
            mensagem: TesteValidator.rotuloStatus(statusAvaliado),
          );
          _isProcessing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro no ciclo: $e')),
        );
        setState(() => _isProcessing = false);
      }
    } finally {
      if (mounted && _falhaPendente == null && !_mostrandoSucesso) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _registrarFalhaEResetar() async {
    final _FalhaPendente? falha = _falhaPendente;
    if (falha == null || _isProcessing) return;

    setState(() => _isProcessing = true);
    try {
      await _persistirResultado(falha.status, falha.potencia);
      await _db.resetarTesteAtualAguardando();
      if (!mounted) return;
      setState(() => _falhaPendente = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Falha registrada. Aguardando novo ciclo.'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao registrar falha: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _persistirResultado(String status, int potencia) async {
    final TesteResult result = TesteResult(
      idOperador: widget.nomeOperador,
      idModelo: widget.modelo.idModelo,
      numeroOp: widget.numeroOp,
      correnteLida: 0,
      potenciaLida: potencia,
      status: status,
      dataHora: DateTime.now(),
      tempoTesteSegundos: _tempoAcionamentoSegundos,
    );
    await _db.salvarTeste(result);
  }

  Widget _infoCard({required String titulo, required String subtitulo}) {
    return Card(
      color: kDipontoAmber.withValues(alpha: 0.15),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: kDipontoNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              style: TextStyle(color: kDipontoNavy.withValues(alpha: 0.8)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _medicaoCard({
    required String rotulo,
    required String valor,
    required String faixa,
    required IconData icon,
  }) {
    return Card(
      color: _cardEscuro,
      child: ListTile(
        leading: Icon(icon, color: kDipontoAmber, size: 32),
        title: Text(rotulo, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          'Faixa: $faixa',
          style: const TextStyle(color: IndustrialTheme.textoSecundario),
        ),
        trailing: Text(
          valor,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: kDipontoAmber,
          ),
        ),
      ),
    );
  }

  Widget _statusCard({
    required String statusEsp,
    required bool cicloFinalizado,
    required String? statusAvaliado,
    required bool aprovado,
    required bool exibirFalha,
    String? mensagemFalha,
  }) {
    Color corFundo;
    Color corTexto;
    String mensagem;

    if (exibirFalha) {
      corFundo = Colors.red.shade900;
      corTexto = Colors.white;
      mensagem = mensagemFalha ?? 'Reprovado';
    } else if (!cicloFinalizado) {
      corFundo = const Color(0xFF1E3A5F);
      corTexto = Colors.lightBlueAccent;
      mensagem = 'Aguardando acionamento do botão na bancada…';
    } else if (statusAvaliado == TesteStatus.erroSensor) {
      corFundo = Colors.orange.shade900;
      corTexto = Colors.orange.shade100;
      mensagem = TesteValidator.rotuloStatus(statusAvaliado!);
    } else if (aprovado) {
      corFundo = Colors.green.shade900;
      corTexto = Colors.greenAccent;
      mensagem = TesteValidator.rotuloStatus(statusAvaliado!);
    } else {
      corFundo = Colors.red.shade900;
      corTexto = Colors.redAccent;
      mensagem = TesteValidator.rotuloStatus(statusAvaliado!);
    }

    return Card(
      color: corFundo,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status ESP: $statusEsp',
              style: TextStyle(color: corTexto.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 8),
            Text(
              mensagem,
              style: TextStyle(
                color: corTexto,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exibirDialogOpConcluida() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) {
        return AlertDialog(
          backgroundColor: _cardEscuro,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events, size: 80, color: kDipontoAmber),
              const SizedBox(height: 20),
              const Text(
                'OP Concluída!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: kDipontoAmber,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Parabéns, ${widget.nomeOperador}! Você testou todas as ${widget.metaOp} sirenes da OP ${widget.numeroOp}.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade300,
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _voltarAoInicio();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: kDipontoAmber,
                  foregroundColor: kDipontoNavy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Voltar ao Início',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _voltarAoInicio() {
    Navigator.of(context).pop();
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return 0;
  }
}
