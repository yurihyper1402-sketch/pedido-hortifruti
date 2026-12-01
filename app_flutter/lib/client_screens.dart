import 'package:flutter/material.dart';

import 'models.dart';
import 'client_order_screens.dart';
import 'product_image.dart';
import 'repository.dart';
import 'theme.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({
    super.key,
    required this.controller,
    required this.onLogout,
  });
  final AppController controller;
  final VoidCallback onLogout;
  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int index = 0;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final BloqueioVenda block;
      try {
        block = await widget.controller.carregarBloqueioVenda();
      } catch (_) {
        // O servidor também verifica o bloqueio ao receber o pedido.
        return;
      }
      if (!mounted || !block.bloqueado) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.block, color: Colors.red),
          title: const Text('Compras bloqueadas'),
          content: Text(block.mensagem),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendi')),
          ],
        ),
      );
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: index,
          children: [
            ProductCatalog(
              controller: widget.controller,
              onCartTap: () => setState(() => index = 1),
            ),
            ClientCart(
              controller: widget.controller,
              onOrderPlaced: () => setState(() {
                revision++;
                index = 2;
              }),
            ),
            ClientOrders(
              key: ValueKey('orders-$revision'),
              repository: widget.controller.repository,
            ),
            ClientNotifications(
              key: ValueKey('notifications-$revision'),
              repository: widget.controller.repository,
            ),
            ClientProfile(
                controller: widget.controller, onLogout: widget.onLogout),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() {
            if (v == 2 || v == 3) revision++;
            index = v;
          }),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.eco_outlined),
              selectedIcon: Icon(Icons.eco),
              label: 'Produtos',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Carrinho',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Pedidos',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_none),
              selectedIcon: Icon(Icons.notifications),
              label: 'Avisos',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil',
            ),
          ],
        ),
      );
}

class ProductCatalog extends StatefulWidget {
  const ProductCatalog(
      {super.key, required this.controller, required this.onCartTap});
  final AppController controller;
  final VoidCallback onCartTap;
  @override
  State<ProductCatalog> createState() => _ProductCatalogState();
}

class _ProductCatalogState extends State<ProductCatalog> {
  late Future<List<Produto>> future;
  final selectedPrices = <int, PrecoProduto>{};
  String search = '';
  @override
  void initState() {
    super.initState();
    future = widget.controller.repository.listarProdutos();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: FutureBuilder<List<Produto>>(
          future: future,
          builder: (_, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Não foi possível carregar os produtos.'),
                    TextButton(
                      onPressed: () => setState(() {
                        future = widget.controller.repository.listarProdutos();
                      }),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final products = snapshot.data!
                .where(
                  (p) =>
                      p.ativo &&
                      '${p.codigo} ${p.nome}'.toLowerCase().contains(
                            search.toLowerCase(),
                          ),
                )
                .toList();
            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Olá, ${widget.controller.usuario?.nome ?? 'cliente'}',
                                style: const TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Catálogo de produtos',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: HortiColors.green,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'Escolha os produtos, unidades e quantidades.',
                                style: TextStyle(color: HortiColors.muted),
                              ),
                              const SizedBox(height: 18),
                              TextField(
                                onChanged: (v) => setState(() => search = v),
                                decoration: const InputDecoration(
                                  hintText: 'Pesquisar por nome ou código',
                                  prefixIcon: Icon(Icons.search),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (products.isEmpty)
                        const SliverFillRemaining(
                          child:
                              Center(child: Text('Nenhum produto encontrado.')),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                          sliver: SliverList.builder(
                            itemCount: products.length,
                            itemBuilder: (_, i) => productCard(products[i]),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.controller.carrinho.isNotEmpty)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: FilledButton.icon(
                        onPressed: widget.onCartTap,
                        icon: const Icon(Icons.shopping_cart_checkout),
                        label: Text(
                            'Ver carrinho • ${money(widget.controller.totalCarrinho)}'),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

  Widget productCard(Produto product) {
    final price = product.precos.isEmpty
        ? null
        : selectedPrices[product.id] ?? product.precos.first;
    final quantity =
        price == null ? 0 : widget.controller.quantity(product, price);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ProductImage(source: product.imagem, width: 68, height: 68),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  Text(
                    product.codigo,
                    style: const TextStyle(
                      fontSize: 12,
                      color: HortiColors.muted,
                    ),
                  ),
                  if (price == null)
                    const Text(
                      'Preço não cadastrado',
                      style: TextStyle(color: HortiColors.muted, fontSize: 12),
                    )
                  else ...[
                    Text(
                      money(price.precoVenda),
                      style: const TextStyle(
                        color: HortiColors.green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<PrecoProduto>(
                        isDense: true,
                        value: price,
                        items: product.precos
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(
                                  unitLabel(item.unidade),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(
                          () => selectedPrices[product.id] = value!,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (price != null) ...[
              IconButton.filledTonal(
                tooltip: 'Diminuir quantidade',
                onPressed: quantity == 0
                    ? null
                    : () => setState(
                          () =>
                              widget.controller.updateCart(product, price, -1),
                        ),
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 24,
                child: Text('$quantity', textAlign: TextAlign.center),
              ),
              IconButton.filled(
                tooltip: 'Aumentar quantidade',
                onPressed: widget.controller.bloqueioVenda.bloqueado
                    ? null
                    : () => setState(
                          () => widget.controller.updateCart(product, price, 1),
                        ),
                icon: const Icon(Icons.add),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ClientProfile extends StatefulWidget {
  const ClientProfile({
    super.key,
    required this.controller,
    required this.onLogout,
  });
  final AppController controller;
  final VoidCallback onLogout;

  @override
  State<ClientProfile> createState() => _ClientProfileState();
}

class _ClientProfileState extends State<ClientProfile> {
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Perfil',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 22),
              Card(
                child: ListTile(
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final saved = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditClientProfileScreen(
                          controller: widget.controller,
                        ),
                      ),
                    );
                    if (!mounted || saved != true) return;
                    setState(() {});
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Cadastro atualizado.')),
                    );
                  },
                  leading: const CircleAvatar(
                    backgroundColor: HortiColors.green,
                    child: Icon(Icons.storefront, color: Colors.white),
                  ),
                  title: Text(widget.controller.usuario?.nome ?? ''),
                  subtitle: Text(widget.controller.usuario?.email ?? ''),
                  trailing: const Icon(Icons.edit_outlined),
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () async {
                  await widget.controller.logout();
                  widget.onLogout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Sair'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      );
}

class EditClientProfileScreen extends StatefulWidget {
  const EditClientProfileScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<EditClientProfileScreen> createState() =>
      _EditClientProfileScreenState();
}

class _EditClientProfileScreenState extends State<EditClientProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fields = {
    for (final field in const [
      'email',
      'telefone',
      'rua',
      'numero',
      'bairro',
      'cidade',
      'cep',
      'senha',
    ])
      field: TextEditingController(),
  };
  final _passwordConfirmation = TextEditingController();
  late final Future<PerfilCliente> _profileFuture;
  bool _fieldsLoaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.controller.obterPerfilCliente();
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    _passwordConfirmation.dispose();
    super.dispose();
  }

  void _loadFields(PerfilCliente profile) {
    if (_fieldsLoaded) return;
    _fields['email']!.text = profile.email;
    _fields['telefone']!.text = profile.telefone;
    _fields['rua']!.text = profile.rua;
    _fields['numero']!.text = profile.numero;
    _fields['bairro']!.text = profile.bairro;
    _fields['cidade']!.text = profile.cidade;
    _fields['cep']!.text = profile.cep;
    _fieldsLoaded = true;
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Informe $label.' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.controller.atualizarPerfilCliente({
        for (final entry in _fields.entries)
          if (entry.key != 'senha') entry.key: entry.value.text.trim(),
        'senha': _fields['senha']!.text.isEmpty ? null : _fields['senha']!.text,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    String key,
    String label, {
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool obscureText = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _fields[key],
          keyboardType: keyboardType,
          obscureText: obscureText,
          textCapitalization: keyboardType == TextInputType.emailAddress
              ? TextCapitalization.none
              : TextCapitalization.words,
          decoration: InputDecoration(labelText: label),
          validator: validator ?? (value) => _required(value, label),
        ),
      );

  Widget _readOnlyField(String value, String label, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: value,
          readOnly: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            suffixIcon: const Icon(Icons.lock_outline),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Editar cadastro')),
        body: FutureBuilder<PerfilCliente>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Não foi possível carregar seus dados.'),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Voltar'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final profile = snapshot.data!;
            _loadFields(profile);
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Dados da empresa',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  _readOnlyField(
                    profile.nome,
                    'Razão social',
                    Icons.storefront_outlined,
                  ),
                  _readOnlyField(profile.cnpj, 'CNPJ', Icons.badge_outlined),
                  const SizedBox(height: 4),
                  const Text(
                    'Contato e endereço',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    'email',
                    'E-mail',
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty) return 'Informe o e-mail.';
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                        return 'Informe um e-mail válido.';
                      }
                      return null;
                    },
                  ),
                  _field(
                    'telefone',
                    'Telefone',
                    keyboardType: TextInputType.phone,
                  ),
                  _field('rua', 'Rua'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: _field(
                          'numero',
                          'Número',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: _field('bairro', 'Bairro')),
                    ],
                  ),
                  _field('cidade', 'Cidade'),
                  _field(
                    'cep',
                    'CEP',
                    keyboardType: TextInputType.number,
                  ),
                  _field(
                    'senha',
                    'Nova senha (opcional)',
                    validator: (value) {
                      if (value == null || value.isEmpty) return null;
                      return value.length >= 6
                          ? null
                          : 'A senha deve ter pelo menos 6 caracteres.';
                    },
                    obscureText: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: TextFormField(
                      controller: _passwordConfirmation,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar nova senha',
                      ),
                      validator: (value) {
                        final password = _fields['senha']!.text;
                        if (password.isEmpty) return null;
                        return value == password
                            ? null
                            : 'As senhas não coincidem.';
                      },
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Salvando...' : 'Salvar alterações'),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
