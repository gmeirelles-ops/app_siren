import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import 'admin_panel_screen.dart';
import 'login_screen.dart';
import 'ranking_screen.dart';
import 'reports_screen.dart';
import 'hardware_settings_screen.dart';
import 'setup_screen.dart';

/// Casca principal pós-login com RBAC (operador vs gestor).
class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.nomeOperador,
    required this.isAdmin,
  });

  final String nomeOperador;
  final bool isAdmin;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static const int _idxSetup = 0;
  static const int _idxRelatorios = 1;
  static const int _idxRanking = 2;
  static const int _idxGestor = 3;
  static const int _idxLogout = 4;

  /// Operador comum: apenas bancada (índice 0).
  int get _indiceSeguro =>
      widget.isAdmin ? _selectedIndex.clamp(0, 3) : 0;

  String get _tituloAtual {
    if (!widget.isAdmin) return 'Bancada de Teste';
    switch (_indiceSeguro) {
      case _idxSetup:
        return 'Bancada de Teste';
      case _idxRelatorios:
        return 'Relatórios de Qualidade';
      case _idxRanking:
        return 'Produtividade Diária';
      case _idxGestor:
        return 'Área do Gestor';
      default:
        return 'QA Diponto';
    }
  }

  void _selecionarItem(int index) {
    if (index == _idxLogout) {
      _logout();
      return;
    }

    // RBAC: operador não acessa relatórios, ranking nem cadastros.
    if (!widget.isAdmin) {
      if (index != _idxSetup) return;
      setState(() => _selectedIndex = _idxSetup);
      return;
    }

    setState(() => _selectedIndex = index);
    Navigator.of(context).pop();
  }

  void _abrirConfiguracoesHardware() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HardwareSettingsScreen(isAdmin: widget.isAdmin),
      ),
    );
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: IndustrialTheme.darkShell(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_tituloAtual),
          automaticallyImplyLeading: widget.isAdmin,
          actions: [
            if (widget.isAdmin)
              IconButton(
                icon: const Icon(Icons.memory),
                tooltip: 'Integrações',
                onPressed: _abrirConfiguracoesHardware,
              ),
            if (!widget.isAdmin)
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Sair',
                onPressed: _logout,
              ),
          ],
        ),
        drawer: widget.isAdmin ? _buildDrawerGestor() : null,
        body: widget.isAdmin ? _corpoGestor() : _corpoOperador(),
      ),
    );
  }

  Widget _corpoOperador() {
    return SetupScreen(
      nomeOperador: widget.nomeOperador,
      embeddedInMain: true,
    );
  }

  Widget _corpoGestor() {
    return IndexedStack(
      index: _indiceSeguro,
      children: [
        SetupScreen(
          nomeOperador: widget.nomeOperador,
          embeddedInMain: true,
        ),
        const ReportsScreen(),
        const RankingScreen(),
        AdminPanelScreen(
          embeddedInMain: true,
          nomeGestor: widget.nomeOperador,
        ),
      ],
    );
  }

  Widget _buildDrawerGestor() {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: IndustrialTheme.card),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: kDipontoAmber,
              child: Icon(
                Icons.admin_panel_settings,
                color: kDipontoNavy,
                size: 32,
              ),
            ),
            accountName: Text(
              widget.nomeOperador,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            accountEmail: const Text(
              'Gestor Logado',
              style: TextStyle(color: IndustrialTheme.textoSecundario),
            ),
          ),
          _itemDrawer(
            index: _idxSetup,
            icon: Icons.precision_manufacturing,
            label: '1. Bancada de Teste',
          ),
          _itemDrawer(
            index: _idxRelatorios,
            icon: Icons.fact_check,
            label: '2. Relatórios de Qualidade',
          ),
          _itemDrawer(
            index: _idxRanking,
            icon: Icons.leaderboard,
            label: '3. Produtividade Diária',
          ),
          _itemDrawer(
            index: _idxGestor,
            icon: Icons.settings,
            label: '4. Área do Gestor (Cadastros)',
          ),
          ListTile(
            leading: const Icon(Icons.memory, color: kDipontoAmber),
            title: const Text(
              '5. Integrações',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.of(context).pop();
              _abrirConfiguracoesHardware();
            },
          ),
          const Divider(),
          _itemDrawer(
            index: _idxLogout,
            icon: Icons.logout,
            label: '6. Sair (Logout)',
            cor: Colors.red.shade300,
          ),
        ],
      ),
    );
  }

  Widget _itemDrawer({
    required int index,
    required IconData icon,
    required String label,
    Color? cor,
  }) {
    final bool selecionado =
        index == _indiceSeguro && index != _idxLogout;
    return ListTile(
      leading: Icon(
        icon,
        color: selecionado
            ? kDipontoAmber
            : (cor ?? IndustrialTheme.textoSecundario),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: selecionado ? kDipontoAmber : (cor ?? Colors.white),
          fontWeight: selecionado ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: selecionado,
      onTap: () => _selecionarItem(index),
    );
  }
}
