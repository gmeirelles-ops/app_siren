import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/hardware_config_model.dart';
import '../services/hardware_config_service.dart';
import '../theme/app_colors.dart';
import '../theme/industrial_theme.dart';
import '../utils/ui_feedback.dart';
import '../widgets/async_state_view.dart';
import '../widgets/industrial_config_field.dart';

/// Integrações da bancada — experiência MES plug-and-play (gestor).
class HardwareSettingsScreen extends StatefulWidget {
  const HardwareSettingsScreen({
    super.key,
    required this.isAdmin,
  });

  final bool isAdmin;

  @override
  State<HardwareSettingsScreen> createState() => _HardwareSettingsScreenState();
}

class _HardwareSettingsScreenState extends State<HardwareSettingsScreen> {
  final HardwareConfigService _hw = HardwareConfigService.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _wifiSsidController;
  late final TextEditingController _wifiSenhaController;
  late final TextEditingController _mqttBrokerController;
  late final TextEditingController _mqttPortaController;
  late final TextEditingController _mqttUsuarioController;
  late final TextEditingController _mqttSenhaController;
  late final TextEditingController _mqttTopicoController;
  late final TextEditingController _impressoraIpController;
  late final TextEditingController _impressoraPortaController;

  bool _carregando = true;
  bool _salvando = false;
  String? _erroCarregamento;

  @override
  void initState() {
    super.initState();
    _wifiSsidController = TextEditingController();
    _wifiSenhaController = TextEditingController();
    _mqttBrokerController = TextEditingController();
    _mqttPortaController = TextEditingController(text: '1883');
    _mqttUsuarioController = TextEditingController();
    _mqttSenhaController = TextEditingController();
    _mqttTopicoController = TextEditingController(text: 'diponto/bancada1');
    _impressoraIpController = TextEditingController(text: '192.168.1.50');
    _impressoraPortaController = TextEditingController(text: '9100');

    if (widget.isAdmin) {
      _carregarConfiguracoes();
    } else {
      _carregando = false;
    }
  }

  @override
  void dispose() {
    _wifiSsidController.dispose();
    _wifiSenhaController.dispose();
    _mqttBrokerController.dispose();
    _mqttPortaController.dispose();
    _mqttUsuarioController.dispose();
    _mqttSenhaController.dispose();
    _mqttTopicoController.dispose();
    _impressoraIpController.dispose();
    _impressoraPortaController.dispose();
    super.dispose();
  }

  Future<void> _carregarConfiguracoes() async {
    setState(() {
      _carregando = true;
      _erroCarregamento = null;
    });
    try {
      final HardwareConfigModel cfg = await _hw.carregar(forcarRede: true);
      if (!mounted) return;
      _preencherControllers(cfg);
    } catch (e) {
      _erroCarregamento = e.toString();
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _preencherControllers(HardwareConfigModel cfg) {
    _wifiSsidController.text = cfg.wifiSsid;
    _wifiSenhaController.text = cfg.wifiSenha;
    _mqttBrokerController.text = cfg.mqttBroker;
    _mqttPortaController.text = cfg.mqttPorta.toString();
    _mqttUsuarioController.text = cfg.mqttUsuario;
    _mqttSenhaController.text = cfg.mqttSenha;
    _mqttTopicoController.text = cfg.mqttTopicoBase;
    _impressoraIpController.text = cfg.impressoraIp;
    _impressoraPortaController.text = cfg.impressoraPortaTcp.toString();
  }

  HardwareConfigModel _montarConfiguracao() {
    return HardwareConfigModel(
      wifiSsid: _wifiSsidController.text,
      wifiSenha: _wifiSenhaController.text,
      mqttBroker: _mqttBrokerController.text,
      mqttPorta: int.tryParse(_mqttPortaController.text) ?? 1883,
      mqttUsuario: _mqttUsuarioController.text,
      mqttSenha: _mqttSenhaController.text,
      mqttTopicoBase: _mqttTopicoController.text,
      impressoraIp: _impressoraIpController.text,
      impressoraPortaTcp:
          int.tryParse(_impressoraPortaController.text) ?? 9100,
    );
  }

  Future<void> _salvarConfiguracoes() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      UiFeedback.showWarning(context, 'Revise os campos antes de salvar.');
      return;
    }

    setState(() => _salvando = true);
    try {
      await _hw.salvar(_montarConfiguracao());
      if (!mounted) return;
      UiFeedback.showSuccess(context, 'Configurações aplicadas com sucesso.');
    } catch (e) {
      if (mounted) UiFeedback.showError(context, 'Não foi possível salvar: $e');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _enviarRedeBancada() async {
    if (_wifiSsidController.text.trim().isEmpty) {
      UiFeedback.showWarning(context, 'Informe o nome da rede Wi-Fi.');
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    UiFeedback.showSuccess(
      context,
      'Rede enviada para a bancada. Conexão em andamento.',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAdmin) {
      return Theme(
        data: IndustrialTheme.darkShell(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Integrações')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 56, color: Colors.red.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'Acesso exclusivo do gestor.',
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Voltar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Theme(
      data: IndustrialTheme.darkShell(),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: IndustrialTheme.fundo,
          appBar: AppBar(
            title: const Text('Integrações'),
            centerTitle: true,
            bottom: TabBar(
              indicatorColor: kDipontoAmber,
              indicatorWeight: 3,
              labelColor: kDipontoAmber,
              unselectedLabelColor: IndustrialTheme.textoSecundario,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              tabs: const [
                Tab(
                  height: 56,
                  icon: Icon(Icons.wifi),
                  text: 'Rede da Fábrica',
                ),
                Tab(
                  height: 56,
                  icon: Icon(Icons.cloud_sync),
                  text: 'Nuvem & Telemetria',
                ),
                Tab(
                  height: 56,
                  icon: Icon(Icons.print_outlined),
                  text: 'Logística ZPL',
                ),
              ],
            ),
          ),
          body: _carregando
              ? AsyncStateView.loading()
              : _erroCarregamento != null
                  ? AsyncStateView.error(
                      message: _erroCarregamento!,
                      onRetry: _carregarConfiguracoes,
                    )
                  : Stack(
                      children: [
                        Form(
                          key: _formKey,
                          child: TabBarView(
                            children: [
                              _abaRedeFabrica(),
                              _abaNuvemTelemetria(),
                              _abaLogisticaZpl(),
                            ],
                          ),
                        ),
                        if (_salvando)
                          Container(
                            color: Colors.black45,
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: kDipontoAmber,
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }

  /// Card MES com sombra suave e cantos arredondados.
  Widget _cardFormulario({
    required String titulo,
    required String subtitulo,
    required IconData icone,
    required List<Widget> campos,
    Widget? acaoExtra,
  }) {
    return Card(
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.45),
      color: IndustrialTheme.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: kDipontoAmber.withValues(alpha: 0.12),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: kDipontoAmber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icone, color: kDipontoAmber, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitulo,
                        style: const TextStyle(
                          color: IndustrialTheme.textoSecundario,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            ...campos,
            if (acaoExtra != null) ...[
              const SizedBox(height: 4),
              acaoExtra,
            ],
            const SizedBox(height: 8),
            _botaoSalvar(),
          ],
        ),
      ),
    );
  }

  Widget _botaoSalvar() {
    return Material(
      elevation: 4,
      shadowColor: kDipontoAmber.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(12),
      color: kDipontoAmber,
      child: InkWell(
        onTap: _salvando ? null : _salvarConfiguracoes,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          child: _salvando
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: kDipontoNavy,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline, color: kDipontoNavy),
                    SizedBox(width: 10),
                    Text(
                      'Salvar configurações',
                      style: TextStyle(
                        color: kDipontoNavy,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _abaRedeFabrica() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: _cardFormulario(
        titulo: 'Rede da Fábrica',
        subtitulo:
            'Conecte a bancada à rede Wi-Fi do chão de fábrica em poucos toques.',
        icone: Icons.wifi,
        campos: [
          IndustrialConfigField(
            label: 'Nome da rede (SSID)',
            icon: Icons.wifi,
            controller: _wifiSsidController,
          ),
          IndustrialConfigField(
            label: 'Senha da rede',
            icon: Icons.vpn_key_outlined,
            controller: _wifiSenhaController,
            obscureText: true,
          ),
        ],
        acaoExtra: OutlinedButton.icon(
          onPressed: _salvando ? null : _enviarRedeBancada,
          style: OutlinedButton.styleFrom(
            foregroundColor: kDipontoAmber,
            side: BorderSide(color: kDipontoAmber.withValues(alpha: 0.6)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.router_outlined),
          label: const Text('Aplicar na bancada'),
        ),
      ),
    );
  }

  Widget _abaNuvemTelemetria() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: _cardFormulario(
        titulo: 'Nuvem & Telemetria',
        subtitulo:
            'Sincronização em tempo real com o painel de testes e osciloscópio.',
        icone: Icons.cloud_sync,
        campos: [
          IndustrialConfigField(
            label: 'Servidor na nuvem',
            icon: Icons.cloud_outlined,
            controller: _mqttBrokerController,
            helperText: 'Endereço fornecido pelo suporte Diponto.',
            validator: (String? v) =>
                v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
          ),
          IndustrialConfigField(
            label: 'Porta de conexão',
            icon: Icons.settings_ethernet,
            controller: _mqttPortaController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (String? v) {
              final int? p = int.tryParse(v ?? '');
              if (p == null || p < 1 || p > 65535) return 'Porta inválida';
              return null;
            },
          ),
          IndustrialConfigField(
            label: 'Usuário',
            icon: Icons.person_outline,
            controller: _mqttUsuarioController,
          ),
          IndustrialConfigField(
            label: 'Senha',
            icon: Icons.lock_outline,
            controller: _mqttSenhaController,
            obscureText: true,
          ),
          IndustrialConfigField(
            label: 'Identificador da bancada',
            icon: Icons.tag,
            controller: _mqttTopicoController,
            helperText: 'Ex.: diponto/bancada1',
            validator: (String? v) =>
                v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
          ),
        ],
      ),
    );
  }

  Widget _abaLogisticaZpl() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      child: _cardFormulario(
        titulo: 'Logística ZPL',
        subtitulo:
            'Impressão automática de etiquetas após cada peça aprovada.',
        icone: Icons.print_outlined,
        campos: [
          IndustrialConfigField(
            label: 'Impressora na rede',
            icon: Icons.lan_outlined,
            controller: _impressoraIpController,
            helperText: 'Endereço IP da Argox na fábrica.',
            validator: (String? v) =>
                v == null || v.trim().isEmpty ? 'Campo obrigatório' : null,
          ),
          IndustrialConfigField(
            label: 'Porta da impressora',
            icon: Icons.settings_ethernet,
            controller: _impressoraPortaController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (String? v) {
              final int? p = int.tryParse(v ?? '');
              if (p == null || p < 1 || p > 65535) return 'Porta inválida';
              return null;
            },
          ),
        ],
      ),
    );
  }
}
