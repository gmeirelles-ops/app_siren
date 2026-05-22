import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/sirene_model.dart';
import '../models/teste_result_model.dart';
import '../services/database_service.dart';
import '../services/printer_service.dart';
import '../theme/app_colors.dart';
import '../utils/scale_utils.dart';
import '../utils/serial_generator.dart';
import '../utils/teste_validator.dart';
import '../utils/ui_feedback.dart';
import '../widgets/async_state_view.dart';
import '../widgets/live_test_info_card.dart';
import '../widgets/live_test_measurement_card.dart';
import '../widgets/live_test_op_counter_card.dart';
import '../widgets/live_test_status_card.dart';
import '../widgets/oscilloscope_widget.dart';
import '../widgets/sandbox_training_shell.dart';
import '../widgets/sync_status_icon.dart';

/// Argumentos de navegação para [LiveTestScreen].
class LiveTestArgs {
  const LiveTestArgs({
    required this.nomeOperador,
    required this.modelo,
    required this.numeroOp,
    required this.metaOp,
    this.isSandbox = false,
  });

  final String nomeOperador;
  final SireneModel modelo;
  final String numeroOp;
  final int metaOp;
  final bool isSandbox;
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

/// Teste ao vivo com auto-save, osciloscópio e modo sandbox.
class LiveTestScreen extends StatefulWidget {
  const LiveTestScreen({
    super.key,
    required this.nomeOperador,
    required this.modelo,
    required this.numeroOp,
    required this.metaOp,
    this.isSandbox = false,
  });

  final String nomeOperador;
  final SireneModel modelo;
  final String numeroOp;
  final int metaOp;
  final bool isSandbox;

  @override
  State<LiveTestScreen> createState() => _LiveTestScreenState();
}

class _LiveTestScreenState extends State<LiveTestScreen> {
  static const Color _cardEscuro = Color(0xFF1E293B);

  final DatabaseService _db = DatabaseService.instance;

  late int _sirenesRestantes;

  bool _isProcessing = false;
  bool _mostrandoSucesso = false;
  bool _dialogOpConcluidaExibido = false;
  _FalhaPendente? _falhaPendente;

  final List<FlSpot> _amostrasOscilo = [];
  double _eixoTempoSegundos = 0;
  DateTime? _ultimoTickOscilo;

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

  Color get _corDestaque =>
      SandboxTrainingShell.corAcaoPrimaria(widget.isSandbox);

  Future<void> _sincronizarTempoAcionamento() async {
    if (widget.isSandbox) return;
    try {
      await _db.definirTempoTeste(_tempoAcionamentoSegundos);
    } catch (_) {}
  }

  void _atualizarOsciloscopio(Map<String, dynamic>? dados) {
    final String statusEsp = dados?['status']?.toString() ?? '';

    if (statusEsp == 'AGUARDANDO') {
      if (_amostrasOscilo.isNotEmpty || _eixoTempoSegundos > 0) {
        setState(() {
          _amostrasOscilo.clear();
          _eixoTempoSegundos = 0;
          _ultimoTickOscilo = null;
        });
      }
      return;
    }

    final DateTime agora = DateTime.now();
    if (_ultimoTickOscilo != null) {
      final double delta =
          agora.difference(_ultimoTickOscilo!).inMilliseconds / 1000.0;
      if (delta < 0.08) return;
      _eixoTempoSegundos += delta;
    }
    _ultimoTickOscilo = agora;

    final int potencia = _asInt(dados?['potencia_lida']);
    final double watts = ScaleUtils.paraDecimal(potencia);

    setState(() {
      _amostrasOscilo.add(FlSpot(_eixoTempoSegundos, watts));
      if (_amostrasOscilo.length > 120) {
        _amostrasOscilo.removeAt(0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget scaffold = Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor:
            widget.isSandbox ? Colors.red.shade900 : null,
        foregroundColor: Colors.white,
        title: Text(
          widget.isSandbox ? 'Teste — TREINAMENTO' : 'Teste ao vivo',
        ),
        actions: const [SyncStatusIcon()],
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LiveTestOpCounterCard(
                sirenesRestantes: _sirenesRestantes,
                numeroOp: widget.numeroOp,
                progressoOp: _progressoOp,
                corDestaque: _corDestaque,
              ),
              Expanded(
                child: StreamBuilder<Map<String, dynamic>?>(
                  stream: _db.escutarTesteAtual(),
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<Map<String, dynamic>?> snap,
                  ) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return AsyncStateView.loading();
                    }
                    if (snap.hasError) {
                      return AsyncStateView.error(
                        message:
                            'Falha ao escutar a bancada.\n${snap.error}',
                      );
                    }
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _atualizarOsciloscopio(snap.data);
                    });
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

    return SandboxTrainingShell(
      isSandbox: widget.isSandbox,
      child: scaffold,
    );
  }

  Widget _overlaySucesso() {
    return Container(
      color: Colors.green.shade700.withValues(alpha: 0.92),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 96, color: Colors.white),
            const SizedBox(height: 16),
            Text(
              widget.isSandbox ? 'SIMULADO — APROVADO' : 'APROVADO',
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isSandbox
                  ? 'Modo treinamento — sem gravação'
                  : 'Salvando e reiniciando ciclo…',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ],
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
          LiveTestInfoCard(
            titulo: modelo.nome,
            subtitulo:
                'OP: ${widget.numeroOp} · Operador: ${widget.nomeOperador}\n'
                'Relé SSR: $_tempoAcionamentoSegundos s'
                '${widget.isSandbox ? ' · SANDBOX' : ''}',
          ),
          const SizedBox(height: 16),
          OscilloscopeWidget(
            amostras: List<FlSpot>.from(_amostrasOscilo),
            potenciaMinW: modelo.potenciaMin,
            potenciaMaxW: modelo.potenciaMax,
          ),
          const SizedBox(height: 16),
          LiveTestMeasurementCard(
            rotulo: 'Potência',
            valor: ScaleUtils.formatarWatts(potencia),
            faixa:
                '${ScaleUtils.formatarWattsValor(modelo.potenciaMin)} – '
                '${ScaleUtils.formatarWattsValor(modelo.potenciaMax)}',
            icon: Icons.power,
          ),
          const SizedBox(height: 16),
          LiveTestStatusCard(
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
              label: Text(
                widget.isSandbox
                    ? 'Simular Falha e Resetar'
                    : 'Registrar Falha e Resetar',
              ),
            ),
          ],
          if (_isProcessing && !exibirFalha && !_mostrandoSucesso)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: CircularProgressIndicator(color: _corDestaque),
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
        if (widget.isSandbox) {
          _simularEtiquetaTreinamento();
        } else {
          await _gerarEImprimirEtiqueta();
          await _persistirResultado(statusAvaliado, potencia);
        }

        if (!mounted) return;

        setState(() {
          _sirenesRestantes--;
          _mostrandoSucesso = true;
        });

        await Future.delayed(
          Duration(seconds: _tempoAcionamentoSegundos),
        );
        if (!mounted) return;

        if (!widget.isSandbox) {
          await _db.resetarTesteAtualAguardando();
        }
        if (!mounted) return;

        setState(() => _mostrandoSucesso = false);

        if (widget.isSandbox) {
          UiFeedback.showWarning(
            context,
            'Treinamento: ciclo simulado — nenhum dado foi salvo.',
          );
        }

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
        UiFeedback.showError(context, 'Erro no ciclo: $e');
        setState(() => _isProcessing = false);
      }
    } finally {
      if (mounted && _falhaPendente == null && !_mostrandoSucesso) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _simularEtiquetaTreinamento() {
    final int numeroPeca = widget.metaOp - _sirenesRestantes + 1;
    final String serial = SerialGenerator.gerarSerial(
      widget.modelo.codigoProduto,
      numeroPeca,
    );
    if (!mounted) return;
    UiFeedback.showWarning(
      context,
      'Treinamento: etiqueta simulada ($serial) — impressão e Firestore desativados.',
      duration: const Duration(seconds: 5),
    );
  }

  Future<void> _registrarFalhaEResetar() async {
    final _FalhaPendente? falha = _falhaPendente;
    if (falha == null || _isProcessing) return;

    setState(() => _isProcessing = true);
    try {
      if (!widget.isSandbox) {
        await _persistirResultado(falha.status, falha.potencia);
        await _db.resetarTesteAtualAguardando();
      }
      if (!mounted) return;
      setState(() => _falhaPendente = null);
      UiFeedback.showWarning(
        context,
        widget.isSandbox
            ? 'Treinamento: falha simulada — sem registro.'
            : 'Falha registrada. Aguardando novo ciclo.',
      );
    } catch (e) {
      if (mounted) {
        UiFeedback.showError(context, 'Erro ao registrar falha: $e');
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _gerarEImprimirEtiqueta() async {
    final int numeroPeca = widget.metaOp - _sirenesRestantes + 1;
    final String serialGenerated = SerialGenerator.gerarSerial(
      widget.modelo.codigoProduto,
      numeroPeca,
    );

    try {
      await PrinterService.instance.imprimirEtiqueta(serialGenerated);
    } catch (e) {
      if (mounted) {
        UiFeedback.showWarning(
          context,
          'Falha na impressão da etiqueta: $e',
        );
      }
    }

    if (!mounted) return;
    UiFeedback.showSuccess(
      context,
      'Etiqueta Gerada: $serialGenerated',
      duration: const Duration(seconds: 4),
    );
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
              Icon(
                Icons.emoji_events,
                size: 80,
                color: widget.isSandbox
                    ? SandboxTrainingShell.corAcaoPrimaria(true)
                    : kDipontoAmber,
              ),
              const SizedBox(height: 20),
              Text(
                widget.isSandbox ? 'Treinamento Concluído' : 'OP Concluída!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: widget.isSandbox
                      ? SandboxTrainingShell.corAcaoPrimaria(true)
                      : kDipontoAmber,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.isSandbox
                    ? 'Simulação finalizada para ${widget.nomeOperador}. '
                        'Nenhum resultado foi persistido.'
                    : 'Parabéns, ${widget.nomeOperador}! Você testou todas as '
                        '${widget.metaOp} sirenes da OP ${widget.numeroOp}.',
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
                  backgroundColor: _corDestaque,
                  foregroundColor:
                      SandboxTrainingShell.corTextoAcaoPrimaria(
                    widget.isSandbox,
                  ),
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
