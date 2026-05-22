import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/sirene_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import '../utils/ui_feedback.dart';
import '../widgets/async_state_view.dart';
import '../widgets/sandbox_training_shell.dart';
import '../widgets/sync_status_icon.dart';
import 'dashboard_screen.dart';
import 'live_test_screen.dart';

/// Configuração do ciclo: modelo (Firestore), OP e meta.
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.nomeOperador,
    this.embeddedInMain = false,
  });

  final String nomeOperador;
  final bool embeddedInMain;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final DatabaseService _db = DatabaseService.instance;
  final TextEditingController _numeroOpController = TextEditingController();
  final TextEditingController _metaOpController = TextEditingController();

  String? _modeloIdSelecionado;
  List<SireneModel> _modelosAtuais = const [];
  bool _injetandoModelos = false;
  bool _iniciandoTeste = false;
  bool _modoSandbox = false;

  String _chaveModelo(SireneModel modelo) {
    final String id = modelo.idModelo.trim();
    if (id.isNotEmpty) return id;
    return 'nome:${modelo.nome.trim()}';
  }

  List<SireneModel> _modelosUnicos(List<SireneModel> origem) {
    final Map<String, SireneModel> porChave = {};
    for (final SireneModel m in origem) {
      final String chave = _chaveModelo(m);
      if (chave.isEmpty || chave == 'nome:') continue;
      porChave.putIfAbsent(chave, () => m);
    }
    final List<SireneModel> lista = porChave.values.toList()
      ..sort((SireneModel a, SireneModel b) => a.nome.compareTo(b.nome));
    return lista;
  }

  String? _idSelecionadoValido(List<SireneModel> modelos) {
    if (modelos.isEmpty) return null;
    if (_modeloIdSelecionado != null &&
        modelos.any((SireneModel m) => _chaveModelo(m) == _modeloIdSelecionado)) {
      return _modeloIdSelecionado;
    }
    return _chaveModelo(modelos.first);
  }

  SireneModel? _modeloPorChave(List<SireneModel> modelos, String? chave) {
    if (chave == null) return null;
    for (final SireneModel m in modelos) {
      if (_chaveModelo(m) == chave) return m;
    }
    return null;
  }

  Future<void> _injetarModelosTeste() async {
    setState(() => _injetandoModelos = true);
    try {
      await _db.injetarModelosTeste();
      if (!mounted) return;
      UiFeedback.showSuccess(
        context,
        'Modelos de teste injetados com sucesso!',
      );
    } catch (e) {
      if (!mounted) return;
      UiFeedback.showError(context, 'Falha ao injetar modelos: $e');
    } finally {
      if (mounted) setState(() => _injetandoModelos = false);
    }
  }

  Future<void> _iniciarTeste(List<SireneModel> modelos) async {
    if (!mounted) return;

    final String? chave = _idSelecionadoValido(modelos);
    final SireneModel? modelo = _modeloPorChave(modelos, chave);

    final String numeroOp = _numeroOpController.text.trim();
    final String metaTexto = _metaOpController.text.trim();
    final int? metaOp = int.tryParse(metaTexto);

    if (modelo == null) {
      UiFeedback.showWarning(context, 'Selecione um modelo de sirene.');
      return;
    }
    if (numeroOp.isEmpty) {
      UiFeedback.showWarning(context, 'Informe o número da OP.');
      return;
    }
    if (metaOp == null || metaOp <= 0) {
      UiFeedback.showWarning(
        context,
        'Informe a meta da OP (quantidade de sirenes).',
      );
      return;
    }

    setState(() => _iniciandoTeste = true);
    try {
      await _db.definirTempoTeste(modelo.tempoTesteSegundos);
    } catch (e) {
      if (!mounted) return;
      UiFeedback.showWarning(
        context,
        'Aviso: não foi possível enviar tempo_teste ao ESP32: $e',
      );
    } finally {
      if (mounted) setState(() => _iniciandoTeste = false);
    }

    if (!mounted) return;

    Navigator.of(context).pushNamed(
      '/live-test',
      arguments: LiveTestArgs(
        nomeOperador: widget.nomeOperador,
        modelo: modelo,
        numeroOp: numeroOp,
        metaOp: metaOp,
        isSandbox: _modoSandbox,
      ),
    );
  }

  @override
  void dispose() {
    _modeloIdSelecionado = null;
    _numeroOpController.dispose();
    _metaOpController.dispose();
    super.dispose();
  }

  Widget _formularioModelos(List<SireneModel> modelos) {
    if (modelos.isEmpty) {
      if (_modeloIdSelecionado != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _modeloIdSelecionado = null);
        });
      }
      return const Card(
        color: IndustrialTheme.card,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Nenhum modelo cadastrado. Cadastre em Área do Gestor → Modelos.',
            style: TextStyle(color: IndustrialTheme.textoSecundario),
          ),
        ),
      );
    }

    final String? valorAtual = _idSelecionadoValido(modelos);
    if (valorAtual == null) {
      return const SizedBox.shrink();
    }

    final SireneModel? modelo = _modeloPorChave(modelos, valorAtual);
    if (modelo == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: DropdownButtonFormField<String>(
            key: ValueKey<String>('modelo_$valorAtual'),
            initialValue: valorAtual,
            dropdownColor: IndustrialTheme.card,
            decoration: const InputDecoration(
              labelText: 'Modelo da Sirene',
              border: OutlineInputBorder(),
            ),
            items: modelos
                .map(
                  (SireneModel m) => DropdownMenuItem<String>(
                    value: _chaveModelo(m),
                    child: Text(m.nome),
                  ),
                )
                .toList(),
            onChanged: (String? value) {
              if (!mounted) return;
              setState(() => _modeloIdSelecionado = value);
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Potência: ${modelo.potenciaMin.toStringAsFixed(1)}–'
          '${modelo.potenciaMax.toStringAsFixed(1)} W · '
          'Relé: ${modelo.tempoTesteSegundos}s',
          style: const TextStyle(
            color: kDipontoAmber,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _barraAcoesEmbutida() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          icon: _injetandoModelos
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: kDipontoAmber,
                  ),
                )
              : const Icon(
                  Icons.cloud_upload,
                  color: kDipontoAmber,
                ),
          tooltip: 'Injetar modelos de teste',
          onPressed: _injetandoModelos ? null : _injetarModelosTeste,
        ),
        const SyncStatusIcon(),
        IconButton(
          icon: const Icon(Icons.pie_chart, color: kDipontoAmber),
          tooltip: 'Dashboard',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DashboardScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _corpoFormulario() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embeddedInMain) ...[
            _barraAcoesEmbutida(),
            const SizedBox(height: 8),
          ],
          StreamBuilder<List<SireneModel>>(
            stream: _db.streamModelos(),
            builder: (
              BuildContext context,
              AsyncSnapshot<List<SireneModel>> snap,
            ) {
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return AsyncStateView.loading();
              }
              if (snap.hasError) {
                return AsyncStateView.error(
                  message: 'Não foi possível carregar os modelos.\n${snap.error}',
                );
              }

              final List<SireneModel> modelos =
                  _modelosUnicos(snap.data ?? []);
              _modelosAtuais = modelos;
              return _formularioModelos(modelos);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _numeroOpController,
            decoration: const InputDecoration(
              labelText: 'Número da OP',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.assignment),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _metaOpController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Meta da OP (Qtd de Sirenes)',
              hintText: 'Ex: 150',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.flag_outlined),
            ),
          ),
          Card(
            color: _modoSandbox
                ? Colors.red.shade900.withValues(alpha: 0.35)
                : IndustrialTheme.card,
            child: SwitchListTile(
              value: _modoSandbox,
              activeThumbColor: SandboxTrainingShell.corAcaoPrimaria(true),
              title: const Text(
                'Modo Treinamento (Sandbox)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Resultados e etiquetas não serão salvos',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                ),
              ),
              onChanged: (bool value) => setState(() => _modoSandbox = value),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed:
                _iniciandoTeste ? null : () => _iniciarTeste(_modelosAtuais),
            style: FilledButton.styleFrom(
              backgroundColor: _modoSandbox
                  ? SandboxTrainingShell.corAcaoPrimaria(true)
                  : kDipontoAmber,
              foregroundColor: _modoSandbox
                  ? SandboxTrainingShell.corTextoAcaoPrimaria(true)
                  : kDipontoNavy,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: _iniciandoTeste
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kDipontoNavy,
                    ),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(
              _iniciandoTeste
                  ? 'Preparando bancada…'
                  : _modoSandbox
                      ? 'Iniciar treinamento (Sandbox)'
                      : 'Iniciar teste ao vivo',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget corpo = _corpoFormulario();

    if (widget.embeddedInMain) {
      return Scaffold(
        primary: false,
        backgroundColor: Colors.transparent,
        body: Material(
          color: Colors.transparent,
          child: corpo,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Configuração'),
            Text(
              'Operador Logado: ${widget.nomeOperador}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: _injetandoModelos
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload),
            tooltip: 'Injetar modelos de teste (Firestore)',
            onPressed: _injetandoModelos ? null : _injetarModelosTeste,
          ),
          const SyncStatusIcon(),
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Dashboard',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DashboardScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Material(
        color: Colors.transparent,
        child: corpo,
      ),
    );
  }
}
