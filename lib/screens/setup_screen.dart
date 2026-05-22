import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/sirene_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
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

  SireneModel? _modeloSelecionado;
  bool _injetandoModelos = false;
  bool _iniciandoTeste = false;

  void _garantirModeloSelecionado(List<SireneModel> modelos) {
    if (modelos.isEmpty) {
      _modeloSelecionado = null;
      return;
    }
    if (_modeloSelecionado == null ||
        !modelos.any(
          (SireneModel m) => m.idModelo == _modeloSelecionado!.idModelo,
        )) {
      _modeloSelecionado = modelos.first;
    }
  }

  Future<void> _injetarModelosTeste() async {
    setState(() => _injetandoModelos = true);
    try {
      await _db.injetarModelosTeste();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modelos de teste injetados com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao injetar modelos: $e')),
      );
    } finally {
      if (mounted) setState(() => _injetandoModelos = false);
    }
  }

  Future<void> _iniciarTeste() async {
    final String numeroOp = _numeroOpController.text.trim();
    final String metaTexto = _metaOpController.text.trim();
    final int? metaOp = int.tryParse(metaTexto);
    final SireneModel? modelo = _modeloSelecionado;

    if (modelo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um modelo de sirene.')),
      );
      return;
    }
    if (numeroOp.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o número da OP.')),
      );
      return;
    }
    if (metaOp == null || metaOp <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe a meta da OP (quantidade de sirenes).'),
        ),
      );
      return;
    }

    setState(() => _iniciandoTeste = true);
    try {
      await _db.definirTempoTeste(modelo.tempoTesteSegundos);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Aviso: não foi possível enviar tempo_teste ao ESP32: $e',
          ),
          backgroundColor: Colors.orange,
        ),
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
      ),
    );
  }

  @override
  void dispose() {
    _numeroOpController.dispose();
    _metaOpController.dispose();
    super.dispose();
  }

  Widget _formularioModelos(List<SireneModel> modelos) {
    _garantirModeloSelecionado(modelos);

    if (modelos.isEmpty) {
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

    final SireneModel modelo = _modeloSelecionado!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<SireneModel>(
          value: _modeloSelecionado,
          decoration: const InputDecoration(
            labelText: 'Modelo da Sirene',
            border: OutlineInputBorder(),
          ),
          items: modelos
              .map(
                (SireneModel m) => DropdownMenuItem<SireneModel>(
                  value: m,
                  child: Text(m.nome),
                ),
              )
              .toList(),
          onChanged: (SireneModel? value) {
            setState(() => _modeloSelecionado = value);
          },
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

  Widget _corpoFormulario() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embeddedInMain)
            Row(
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
            ),
          if (widget.embeddedInMain) const SizedBox(height: 8),
          StreamBuilder<List<SireneModel>>(
            stream: _db.streamModelos(),
            builder: (
              BuildContext context,
              AsyncSnapshot<List<SireneModel>> snap,
            ) {
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(color: kDipontoAmber),
                  ),
                );
              }
              if (snap.hasError) {
                return Text(
                  'Erro ao carregar modelos: ${snap.error}',
                  style: const TextStyle(color: Colors.redAccent),
                );
              }
              return _formularioModelos(snap.data ?? []);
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
          const Spacer(),
          FilledButton.icon(
            onPressed: _iniciandoTeste ? null : _iniciarTeste,
            style: FilledButton.styleFrom(
              backgroundColor: kDipontoAmber,
              foregroundColor: kDipontoNavy,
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
              _iniciandoTeste ? 'Preparando bancada…' : 'Iniciar teste ao vivo',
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
      return corpo;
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
      body: corpo,
    );
  }
}
