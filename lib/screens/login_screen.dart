import 'package:flutter/material.dart';

import '../models/operador_model.dart';
import '../services/database_service.dart';
import '../theme/app_colors.dart';
import '../utils/ui_feedback.dart';
import '../widgets/async_state_view.dart';
import 'main_screen.dart';

/// Porta de entrada da bancada – operadores em tempo real (Firestore).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _fundoEscuro = Color(0xFF0F172A);
  static const String _senhaGestor = '9999';

  final DatabaseService _db = DatabaseService.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _operadorIdSelecionado;

  @override
  void dispose() {
    _operadorIdSelecionado = null;
    super.dispose();
  }

  List<OperadorModel> _operadoresUnicos(List<OperadorModel> origem) {
    final Map<String, OperadorModel> porId = {};
    for (final OperadorModel op in origem) {
      final String id = op.id.trim();
      if (id.isEmpty) continue;
      porId.putIfAbsent(id, () => op);
    }
    final List<OperadorModel> lista = porId.values.toList()
      ..sort((OperadorModel a, OperadorModel b) => a.nome.compareTo(b.nome));
    return lista;
  }

  String? _idSelecionadoValido(List<OperadorModel> operadores) {
    if (operadores.isEmpty) return null;
    if (_operadorIdSelecionado != null &&
        operadores.any((OperadorModel o) => o.id == _operadorIdSelecionado)) {
      return _operadorIdSelecionado;
    }
    return operadores.first.id;
  }

  OperadorModel? _operadorPorId(List<OperadorModel> operadores, String? id) {
    if (id == null) return null;
    for (final OperadorModel op in operadores) {
      if (op.id == id) return op;
    }
    return null;
  }

  void _iniciarTurno(List<OperadorModel> operadores) {
    if (!mounted) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final String? id = _idSelecionadoValido(operadores);
    final OperadorModel? operador = _operadorPorId(operadores, id);
    if (operador == null) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainScreen(
          nomeOperador: operador.nome,
          isAdmin: false,
        ),
      ),
    );
  }

  Future<void> _abrirAcessoGestor() async {
    if (!mounted) return;

    final String? senha = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => const _DialogSenhaGestor(),
    );

    if (!mounted || senha == null) return;

    if (senha == _senhaGestor) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const MainScreen(
            nomeOperador: 'Gestor QA',
            isAdmin: true,
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    _mostrarErro('Senha incorreta.');
  }

  void _mostrarErro(String mensagem) {
    if (!mounted) return;
    UiFeedback.showError(context, mensagem);
  }

  Widget _dropdownOperadores(List<OperadorModel> operadores) {
    final String? valorAtual = _idSelecionadoValido(operadores);
    if (valorAtual == null) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.transparent,
      child: DropdownButtonFormField<String>(
        key: ValueKey<String>('operador_$valorAtual'),
        initialValue: valorAtual,
        dropdownColor: const Color(0xFF1E293B),
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: _campoDecoracao(
          label: 'Operador',
          icon: Icons.person_outline,
        ),
        items: operadores
            .map(
              (OperadorModel op) => DropdownMenuItem<String>(
                value: op.id,
                child: Text(op.nome),
              ),
            )
            .toList(),
        onChanged: (String? value) {
          if (!mounted) return;
          setState(() => _operadorIdSelecionado = value);
        },
        validator: (String? value) {
          if (value == null || value.isEmpty) {
            return 'Selecione um operador';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundoEscuro,
      body: SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/logo.png',
                            width: 200,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'QA Diponto',
                            style: TextStyle(
                              color: kDipontoAmber.withValues(alpha: 0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 40),
                          StreamBuilder<List<OperadorModel>>(
                            stream: _db.streamOperadores(),
                            builder: (
                              BuildContext context,
                              AsyncSnapshot<List<OperadorModel>> snap,
                            ) {
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return AsyncStateView.loading();
                              }
                              if (snap.hasError) {
                                return AsyncStateView.error(
                                  message:
                                      'Não foi possível carregar os operadores.\n${snap.error}',
                                );
                              }

                              final List<OperadorModel> operadores =
                                  _operadoresUnicos(snap.data ?? []);

                              if (operadores.isEmpty) {
                                if (_operadorIdSelecionado != null && mounted) {
                                  WidgetsBinding.instance
                                      .addPostFrameCallback((_) {
                                    if (mounted) {
                                      setState(() => _operadorIdSelecionado = null);
                                    }
                                  });
                                }
                                return const Text(
                                  'Nenhum operador cadastrado.\n'
                                  'Peça ao gestor para cadastrar na Área do Gestor.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.white70),
                                );
                              }

                              return Column(
                                children: [
                                  _dropdownOperadores(operadores),
                                  const SizedBox(height: 36),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 52,
                                    child: FilledButton(
                                      onPressed: () =>
                                          _iniciarTurno(operadores),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: kDipontoAmber,
                                        foregroundColor: kDipontoNavy,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text(
                                        'INICIAR TURNO',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextButton(
                  onPressed: _abrirAcessoGestor,
                  child: Text(
                    'Acesso Restrito (Gestor)',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _campoDecoracao({
    required String label,
    required IconData icon,
  }) {
    const Color borda = Color(0xFF334155);
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade400),
      prefixIcon: Icon(icon, color: kDipontoAmber),
      filled: true,
      fillColor: const Color(0xFF1E293B),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: borda),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kDipontoAmber, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.red.shade400, width: 2),
      ),
    );
  }
}

/// Diálogo isolado: o controller vive e é descartado com o próprio State.
class _DialogSenhaGestor extends StatefulWidget {
  const _DialogSenhaGestor();

  @override
  State<_DialogSenhaGestor> createState() => _DialogSenhaGestorState();
}

class _DialogSenhaGestorState extends State<_DialogSenhaGestor> {
  final TextEditingController _senhaController = TextEditingController();

  @override
  void dispose() {
    _senhaController.dispose();
    super.dispose();
  }

  void _confirmar(BuildContext ctx) {
    final String senha = _senhaController.text;
    Navigator.of(ctx).pop(senha);
  }

  void _cancelar(BuildContext ctx) {
    _senhaController.clear();
    Navigator.of(ctx).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Acesso Restrito'),
      content: TextField(
        controller: _senhaController,
        obscureText: true,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Senha de Acesso',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _confirmar(context),
      ),
      actions: [
        TextButton(
          onPressed: () => _cancelar(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => _confirmar(context),
          child: const Text('Entrar'),
        ),
      ],
    );
  }
}
