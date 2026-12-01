import 'package:flutter/material.dart';

import 'models.dart';
import 'repository.dart';
import 'theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _turn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _scale = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _turn = Tween<double>(begin: -0.16, end: 0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _controller.forward().whenComplete(() {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HortiColors.green,
        body: Center(
          child: ScaleTransition(
            scale: _scale,
            child: RotationTransition(
              turns: _turn,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HortiLeafMark(size: 76),
                  SizedBox(height: 18),
                  Text('horti',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1)),
                  SizedBox(height: 6),
                  Text('HORTIFRÚTI ONLINE',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 5)),
                ],
              ),
            ),
          ),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen(
      {super.key, required this.controller, required this.onAuthenticated});
  final AppController controller;
  final ValueChanged<Usuario> onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email =
      TextEditingController(text: demoMode ? 'cliente@horti.com' : '');
  final _password = TextEditingController(text: demoMode ? '123456' : '');
  bool _loading = false;
  bool _obscure = true;

  Future<void> _execute(Future<Usuario> Function() action) async {
    setState(() => _loading = true);
    try {
      widget.onAuthenticated(await action());
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _OrganicBackground(),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    const HortiLeafMark(size: 58),
                    const SizedBox(height: 16),
                    const Text('Seu pedido de\nhortifrúti aqui',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            height: 1.12,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    const Text('Fresco, simples e toda semana.',
                        style: TextStyle(color: Colors.white70, fontSize: 15)),
                    const SizedBox(height: 44),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black26,
                                blurRadius: 25,
                                offset: Offset(0, 12))
                          ]),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Entrar',
                              style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  color: HortiColors.ink)),
                          const SizedBox(height: 18),
                          TextField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                  labelText: 'E-mail',
                                  prefixIcon:
                                      Icon(Icons.mail_outline_rounded))),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: _obscure,
                            decoration: InputDecoration(
                              labelText: 'Senha',
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(_obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined)),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                              onPressed: _loading
                                  ? null
                                  : () => _execute(() => widget.controller
                                      .login(
                                          _email.text.trim(), _password.text)),
                              child: _loading
                                  ? const SizedBox.square(
                                      dimension: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Text('Entrar')),
                          const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Row(children: [
                                Expanded(child: Divider()),
                                Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('ou')),
                                Expanded(child: Divider())
                              ])),
                          OutlinedButton.icon(
                            onPressed: _loading
                                ? null
                                : () => _execute(widget.controller.loginGoogle),
                            icon: const Text('G',
                                style: TextStyle(
                                    color: Color(0xFF4285F4),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20)),
                            label: const Text('Continuar com o Google'),
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16))),
                          ),
                          TextButton(
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => RegistrationScreen(
                                          repository:
                                              widget.controller.repository))),
                              child: const Text('Criar cadastro de cliente')),
                        ],
                      ),
                    ),
                    if (demoMode)
                      const Padding(
                          padding: EdgeInsets.only(top: 14),
                          child: Text('Modo demonstração ativo',
                              style: TextStyle(color: Colors.white70))),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _OrganicBackground extends StatelessWidget {
  const _OrganicBackground();

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF153D27),
                Color(0xFF2E9B51),
                Color(0xFF713B1F)
              ]),
        ),
        child: Stack(children: [
          Positioned(
              top: -100,
              right: -90,
              child: Container(
                  width: 270,
                  height: 270,
                  decoration: BoxDecoration(
                      color: HortiColors.orange.withValues(alpha: .24),
                      shape: BoxShape.circle))),
          Positioned(
              bottom: -130,
              left: -110,
              child: Container(
                  width: 330,
                  height: 330,
                  decoration: BoxDecoration(
                      color: HortiColors.green.withValues(alpha: .34),
                      shape: BoxShape.circle))),
        ]),
      );
}

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key, required this.repository});
  final HortiRepository repository;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{
    for (final name in [
      'nome',
      'email',
      'senha',
      'cnpj',
      'telefone',
      'rua',
      'numero',
      'bairro',
      'cidade',
      'cep'
    ])
      name: TextEditingController(),
  };
  bool _loading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await widget.repository.cadastrarCliente({
        for (final entry in _fields.entries) entry.key: entry.value.text.trim()
      });
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const PendingApprovalScreen()));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Cadastro do cliente')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Conte sobre o seu negócio',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                  'Após o envio, o administrador analisará o cadastro antes de liberar o acesso.',
                  style: TextStyle(color: HortiColors.muted, height: 1.4)),
              const SizedBox(height: 24),
              _field('nome', 'Nome ou razão social', Icons.storefront_outlined),
              _field('cnpj', 'CNPJ', Icons.badge_outlined),
              _field('email', 'E-mail', Icons.mail_outline,
                  type: TextInputType.emailAddress),
              _field('senha', 'Senha', Icons.lock_outline, obscure: true),
              _field('telefone', 'Telefone', Icons.phone_outlined,
                  type: TextInputType.phone),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Endereço de entrega',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700))),
              _field('cep', 'CEP', Icons.location_on_outlined),
              _field('rua', 'Rua', Icons.signpost_outlined),
              Row(children: [
                Expanded(
                    flex: 2, child: _field('numero', 'Número', Icons.numbers)),
                const SizedBox(width: 12),
                Expanded(
                    flex: 3,
                    child: _field('bairro', 'Bairro', Icons.map_outlined))
              ]),
              _field('cidade', 'Cidade', Icons.location_city_outlined),
              const SizedBox(height: 10),
              FilledButton(
                  onPressed: _loading ? null : _submit,
                  child:
                      Text(_loading ? 'Enviando...' : 'Enviar para aprovação')),
            ],
          ),
        ),
      );

  Widget _field(String key, String label, IconData icon,
          {TextInputType? type, bool obscure = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _fields[key],
          keyboardType: type,
          obscureText: obscure,
          decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Campo obrigatório'
              : null,
        ),
      );
}

class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                        color: HortiColors.lightGreen, shape: BoxShape.circle),
                    child: const Icon(Icons.hourglass_top_rounded,
                        color: HortiColors.green, size: 54)),
                const SizedBox(height: 28),
                const Text('Cadastro enviado!',
                    style:
                        TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                const Text(
                    'Seu acesso será liberado após a aprovação do administrador. Você poderá entrar assim que o cadastro estiver ativo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: HortiColors.muted, height: 1.5, fontSize: 16)),
                const SizedBox(height: 30),
                FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Voltar para o login')),
              ],
            ),
          ),
        ),
      );
}
