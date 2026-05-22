import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/sirene_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import 'login_screen.dart';

/// Cadastros do gestor — Operadores e Modelos de Sirenes (Firestore).
class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key, this.embeddedInMain = false});

  final bool embeddedInMain;

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService.instance;

  late final TabController _tabController;

  final TextEditingController _nomeOperadorController = TextEditingController();
  final GlobalKey<FormState> _formOperador = GlobalKey<FormState>();

  final TextEditingController _nomeModeloController = TextEditingController();
  final TextEditingController _potMinController = TextEditingController();
  final TextEditingController _potMaxController = TextEditingController();
  final TextEditingController _tempoAcionamentoController =
      TextEditingController();
  final GlobalKey<FormState> _formModelo = GlobalKey<FormState>();

  bool _salvandoOperador = false;
  bool _salvandoModelo = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nomeOperadorController.dispose();
    _nomeModeloController.dispose();
    _potMinController.dispose();
    _potMaxController.dispose();
    _tempoAcionamentoController.dispose();
    super.dispose();
  }

  Future<void> _cadastrarOperador() async {
    if (!(_formOperador.currentState?.validate() ?? false)) return;
    setState(() => _salvandoOperador = true);
    try {
      await _db.cadastrarOperador(_nomeOperadorController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operador cadastrado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
      _nomeOperadorController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
      );
    } finally {
      if (mounted) setState(() => _salvandoOperador = false);
    }
  }

  Future<void> _cadastrarModelo() async {
    if (!(_formModelo.currentState?.validate() ?? false)) return;

    final double? potMin = double.tryParse(
      _potMinController.text.replaceAll(',', '.'),
    );
    final double? potMax = double.tryParse(
      _potMaxController.text.replaceAll(',', '.'),
    );
    final int? tempoSeg = int.tryParse(_tempoAcionamentoController.text);

    if (potMin == null ||
        potMax == null ||
        tempoSeg == null ||
        potMin > potMax ||
        tempoSeg <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifique potência mín/máx e tempo de acionamento.'),
        ),
      );
      return;
    }

    setState(() => _salvandoModelo = true);
    try {
      final SireneModel modelo = SireneModel(
        nome: _nomeModeloController.text.trim(),
        potenciaMin: potMin,
        potenciaMax: potMax,
        tempoTesteSegundos: tempoSeg,
      );
      await _db.cadastrarModelo(modelo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modelo cadastrado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
      _nomeModeloController.clear();
      _potMinController.clear();
      _potMaxController.clear();
      _tempoAcionamentoController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
      );
    } finally {
      if (mounted) setState(() => _salvandoModelo = false);
    }
  }

  void _sair() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget conteudo = Column(
      children: [
        TabBar(
          controller: _tabController,
          indicatorColor: kDipontoAmber,
          labelColor: kDipontoAmber,
          unselectedLabelColor: IndustrialTheme.textoSecundario,
          tabs: const [
            Tab(text: 'Operadores'),
            Tab(text: 'Modelos de Sirene'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _abaOperadores(),
              _abaModelos(),
            ],
          ),
        ),
      ],
    );

    if (widget.embeddedInMain) {
      return conteudo;
    }

    return Theme(
      data: IndustrialTheme.darkShell(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Área do Gestor'),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _sair,
            ),
          ],
        ),
        body: conteudo,
      ),
    );
  }

  Widget _abaOperadores() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formOperador,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cadastro de Operadores',
              style: TextStyle(
                color: kDipontoAmber,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Salva na coleção Operadores do Firestore.',
              style: TextStyle(color: IndustrialTheme.textoSecundario),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nomeOperadorController,
              style: const TextStyle(color: Colors.white),
              decoration: _decoracao('Nome do Operador', Icons.person_add),
              textCapitalization: TextCapitalization.words,
              validator: (String? v) =>
                  v == null || v.trim().isEmpty ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _salvandoOperador ? null : _cadastrarOperador,
              style: FilledButton.styleFrom(
                backgroundColor: kDipontoAmber,
                foregroundColor: kDipontoNavy,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: _salvandoOperador
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Cadastrar Operador'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _abaModelos() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formModelo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cadastro de Produtos / Modelos',
              style: TextStyle(
                color: kDipontoAmber,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Potência em Watts (W). Tempo define o acionamento do relé SSR.',
              style: TextStyle(color: IndustrialTheme.textoSecundario),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nomeModeloController,
              style: const TextStyle(color: Colors.white),
              decoration: _decoracao('Nome do Modelo', Icons.category),
              validator: (String? v) =>
                  v == null || v.trim().isEmpty ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _potMinController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: Colors.white),
                    decoration: _decoracao('Potência Mínima (W)', Icons.power),
                    validator: (String? v) =>
                        v == null || v.isEmpty ? 'Obrigatório' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _potMaxController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: Colors.white),
                    decoration: _decoracao('Potência Máxima (W)', Icons.power),
                    validator: (String? v) =>
                        v == null || v.isEmpty ? 'Obrigatório' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tempoAcionamentoController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: Colors.white),
              decoration: _decoracao(
                'Tempo de Acionamento (Segundos)',
                Icons.timer,
              ),
              validator: (String? v) =>
                  v == null || v.isEmpty ? 'Informe o tempo' : null,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _salvandoModelo ? null : _cadastrarModelo,
              style: FilledButton.styleFrom(
                backgroundColor: kDipontoAmber,
                foregroundColor: kDipontoNavy,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: _salvandoModelo
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Cadastrar Modelo'),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoracao(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: IndustrialTheme.textoSecundario),
      prefixIcon: Icon(icon, color: kDipontoAmber),
      filled: true,
      fillColor: IndustrialTheme.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: IndustrialTheme.borda),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: IndustrialTheme.borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kDipontoAmber, width: 2),
      ),
    );
  }
}
