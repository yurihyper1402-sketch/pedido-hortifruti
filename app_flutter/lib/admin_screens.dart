import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'models.dart';
import 'admin_order_history.dart';
import 'order_widgets.dart';
import 'product_image.dart';
import 'repository.dart';
import 'theme.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.controller,
    required this.onLogout,
  });
  final AppController controller;
  final VoidCallback onLogout;
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int index = 0;
  int historyRevision = 0;
  int pricesRevision = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminHome(repository: widget.controller.repository),
      AdminProducts(repository: widget.controller.repository),
      PricesScreen(
        key: ValueKey(pricesRevision),
        repository: widget.controller.repository,
      ),
      AdminOrderHistory(
        key: ValueKey(historyRevision),
        repository: widget.controller.repository,
      ),
      AdminProfile(controller: widget.controller, onLogout: widget.onLogout),
    ];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() {
          if (v == 3) historyRevision++;
          if (v == 2) pricesRevision++;
          index = v;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produtos',
          ),
          NavigationDestination(
            icon: Icon(Icons.sell_outlined),
            selectedIcon: Icon(Icons.sell),
            label: 'Preços',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Histórico',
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
}

class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.repository});
  final HortiRepository repository;
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  late Future<List<ClientePendente>> pending;
  late Future<List<Cliente>> clients;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    pending = widget.repository.listarPendentes();
    clients = widget.repository.listarClientes();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Olá, administrador',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const Text(
              'Selecione um cliente para fazer um pedido.',
              style: TextStyle(color: HortiColors.muted),
            ),
            const SizedBox(height: 18),
            FutureBuilder<List<ClientePendente>>(
              future: pending,
              builder: (_, s) => Card(
                color: const Color(0xFFFFF5E8),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE1B8),
                    child: Icon(
                      Icons.verified_user_outlined,
                      color: HortiColors.orange,
                    ),
                  ),
                  title: const Text(
                    'Aprovações',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    s.hasData
                        ? '${s.data!.length} cadastro(s) aguardando análise'
                        : 'Carregando...',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ApprovalsScreen(repository: widget.repository),
                      ),
                    );
                    if (mounted)
                      setState(() {
                        reload();
                      });
                  },
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Clientes',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            const Text(
              'Toque para solicitar um pedido em nome do cliente.',
              style: TextStyle(color: HortiColors.muted),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Cliente>>(
              future: clients,
              builder: (_, s) {
                if (!s.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return Column(
                  children: s.data!
                      .map(
                        (c) => Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: HortiColors.lightGreen,
                              child: Text(
                                c.nome[0],
                                style: const TextStyle(
                                  color: HortiColors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              c.nome,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text('${c.cidade} • ${c.cnpj}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CustomerOrderScreen(
                                  repository: widget.repository,
                                  cliente: c,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      );
}

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, required this.repository});
  final HortiRepository repository;
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  late Future<List<ClientePendente>> future;
  final approving = <int>{};
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() => future = widget.repository.listarPendentes();

  Future<void> approve(ClientePendente client) async {
    if (approving.contains(client.usuarioId)) return;
    setState(() => approving.add(client.usuarioId));
    try {
      await widget.repository.aprovarCliente(client.usuarioId);
      if (!mounted) return;
      setState(() {
        approving.remove(client.usuarioId);
        reload();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Cliente aprovado com sucesso!'),
            backgroundColor: HortiColors.darkGreen,
            behavior: SnackBarBehavior.floating,
            showCloseIcon: true,
            closeIconColor: Colors.white,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() => approving.remove(client.usuarioId));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Não foi possível aprovar o cliente: $error'),
            behavior: SnackBarBehavior.floating,
            showCloseIcon: true,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Aprovações')),
        body: FutureBuilder<List<ClientePendente>>(
          future: future,
          builder: (_, s) {
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.data!.isEmpty) {
              return const Center(child: Text('Nenhum cadastro pendente.'));
            }
            return ListView(
              padding: const EdgeInsets.all(14),
              children: s.data!
                  .map(
                    (c) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.nome,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              c.email,
                              style: const TextStyle(color: HortiColors.muted),
                            ),
                            const SizedBox(height: 8),
                            Text('CNPJ: ${c.cnpj}'),
                            Text('Cidade: ${c.cidade}'),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: approving.contains(c.usuarioId)
                                  ? null
                                  : () => approve(c),
                              icon: approving.contains(c.usuarioId)
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check),
                              label: Text(
                                approving.contains(c.usuarioId)
                                    ? 'Aprovando...'
                                    : 'Aprovar cadastro',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      );
}

class AdminProducts extends StatefulWidget {
  const AdminProducts({super.key, required this.repository});
  final HortiRepository repository;
  @override
  State<AdminProducts> createState() => _AdminProductsState();
}

class _AdminProductsState extends State<AdminProducts> {
  late Future<List<Produto>> future;
  String search = '';
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() => future = widget.repository.listarProdutos();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: FutureBuilder<List<Produto>>(
          future: future,
          builder: (_, s) {
            if (s.hasError) {
              return _ProductLoadError(
                  onRetry: () => setState(() {
                        reload();
                      }));
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = s.data!
                .where(
                  (p) => '${p.codigo} ${p.nome}'.toLowerCase().contains(
                        search.toLowerCase(),
                      ),
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 2),
                  child: Text(
                    'Produtos',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Cadastre e consulte os produtos.',
                    style: TextStyle(color: HortiColors.muted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: TextField(
                    onChanged: (v) => setState(() => search = v),
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar por nome ou código',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: items.length,
                    itemBuilder: (_, index) => productTile(items[index]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: FilledButton.icon(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductForm(repository: widget.repository),
                        ),
                      );
                      if (ok == true)
                        setState(() {
                          reload();
                        });
                    },
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Novo produto'),
                  ),
                ),
              ],
            );
          },
        ),
      );
  Widget productTile(Produto p) => Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          leading: ProductImage(source: p.imagem, width: 62, height: 62),
          title:
              Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(
            '${p.codigo}\n${p.ativo ? p.descricao : 'INATIVO • ${p.descricao}'}',
          ),
          isThreeLine: true,
          titleAlignment: ListTileTitleAlignment.center,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => editProduct(p),
        ),
      );

  Future<void> editProduct(Produto product) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductForm(
          repository: widget.repository,
          product: product,
        ),
      ),
    );
    if (ok == true && mounted)
      setState(() {
        reload();
      });
  }
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.repository, this.product});
  final HortiRepository repository;
  final Produto? product;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController description;
  XFile? image;
  bool saving = false;
  late bool active;

  bool get editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    active = widget.product?.ativo ?? true;
    name = TextEditingController(text: widget.product?.nome ?? '');
    description = TextEditingController(
      text: widget.product?.descricao ?? '',
    );
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final value = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (value != null && mounted) setState(() => image = value);
  }

  Future<void> save() async {
    if (!(key.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    try {
      final data = <String, dynamic>{
        'nome': name.text.trim(),
        'descricao': description.text.trim(),
        'imagem': image?.path ?? widget.product?.imagem ?? '',
        'ativo': active,
      };
      if (editing) {
        await widget.repository.atualizarProduto(widget.product!.id, data);
      } else {
        await widget.repository.salvarProduto(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar o produto. $error')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> deleteProduct() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir produto?'),
        content: const Text(
          'Esta ação não pode ser desfeita. Produtos usados em pedidos antigos '
          'não podem ser excluídos; nesse caso, inative o produto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.repository.excluirProduto(widget.product!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível excluir o produto. $error')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? requiredText(String? v) =>
      v == null || v.trim().isEmpty ? 'Campo obrigatório.' : null;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: Text(editing ? 'Editar produto' : 'Novo produto')),
        body: Form(
          key: key,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              InkWell(
                onTap: pick,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 190,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDDE5DE)),
                  ),
                  child:
                      image == null && (widget.product?.imagem.isEmpty ?? true)
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: HortiColors.green,
                                  size: 45,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Selecionar imagem',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  'JPG ou PNG',
                                  style: TextStyle(color: HortiColors.muted),
                                ),
                              ],
                            )
                          : image != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.file(File(image!.path),
                                      fit: BoxFit.contain),
                                )
                              : ProductImage(
                                  source: widget.product!.imagem,
                                  borderRadius: 18,
                                ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                editing
                    ? 'Código do produto: ${widget.product!.codigo}'
                    : 'O código será gerado automaticamente ao cadastrar.',
                style: const TextStyle(color: HortiColors.muted),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nome do produto'),
                validator: requiredText,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Descrição'),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: active,
                onChanged:
                    saving ? null : (value) => setState(() => active = value),
                title: const Text('Produto disponível para venda'),
                subtitle: Text(active
                    ? 'Ativo no catálogo dos clientes.'
                    : 'Inativo temporariamente; não aparece para os clientes.'),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.check),
                label: Text(
                  saving
                      ? 'Salvando...'
                      : editing
                          ? 'Salvar alterações'
                          : 'Cadastrar produto',
                ),
              ),
              if (editing) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                  ),
                  onPressed: saving ? null : deleteProduct,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Excluir produto'),
                ),
              ],
            ],
          ),
        ),
      );
}

class PricesScreen extends StatefulWidget {
  const PricesScreen({super.key, required this.repository});
  final HortiRepository repository;
  @override
  State<PricesScreen> createState() => _PricesScreenState();
}

class _PricesScreenState extends State<PricesScreen> {
  late Future<List<Produto>> future;
  String search = '';
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() => future = widget.repository.listarProdutos();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: FutureBuilder<List<Produto>>(
          future: future,
          builder: (_, s) {
            if (s.hasError) {
              return _ProductLoadError(
                  onRetry: () => setState(() {
                        reload();
                      }));
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final query = search.trim().toLowerCase();
            final products = s.data!
                .where(
                  (product) => '${product.codigo} ${product.nome}'
                      .toLowerCase()
                      .contains(query),
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 2),
                  child: Text(
                    'Preços',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Text(
                    'Cadastre unidades e valores de venda.',
                    style: TextStyle(color: HortiColors.muted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: TextField(
                    onChanged: (value) => setState(() => search = value),
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar por nome ou código',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: products
                        .map(
                          (p) => Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              leading: ProductImage(
                                source: p.imagem,
                                width: 58,
                                height: 58,
                              ),
                              title: Text(
                                p.nome,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                '${p.ativo ? '' : 'INATIVO • '}${p.precos.isEmpty ? 'Nenhum preço cadastrado' : p.precos.map(
                                      (price) =>
                                          '${unitLabel(price.unidade)}: ${money(price.precoVenda)}',
                                    ).join('  •  ')}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                final ok = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PriceEditor(
                                      repository: widget.repository,
                                      product: p,
                                    ),
                                  ),
                                );
                                if (ok == true && mounted)
                                  setState(() {
                                    reload();
                                  });
                              },
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            );
          },
        ),
      );
}

class PriceEditor extends StatefulWidget {
  const PriceEditor({
    super.key,
    required this.repository,
    required this.product,
  });
  final HortiRepository repository;
  final Produto product;
  @override
  State<PriceEditor> createState() => _PriceEditorState();
}

class _PriceEditorState extends State<PriceEditor> {
  late List<PriceRow> rows;
  bool saving = false;
  late bool active;
  @override
  void initState() {
    super.initState();
    active = widget.product.ativo;
    rows = widget.product.precos.map(PriceRow.from).toList();
    if (rows.isEmpty) rows.add(PriceRow());
  }

  Future<void> save() async {
    final prices = rows.indexed
        .map(
          (e) => PrecoProduto(
            id: e.$2.id == 0
                ? DateTime.now().microsecondsSinceEpoch + e.$1
                : e.$2.id,
            unidade: e.$2.unit,
            precoCompra:
                double.tryParse(e.$2.buy.text.replaceAll(',', '.')) ?? 0,
            precoVenda:
                double.tryParse(e.$2.sell.text.replaceAll(',', '.')) ?? 0,
          ),
        )
        .toList();
    if (prices.any((p) => p.precoVenda <= 0)) {
      final noPriceEntered = rows.every((row) => row.sell.text.trim().isEmpty);
      if (noPriceEntered && active != widget.product.ativo) {
        if (saving) return;
        setState(() => saving = true);
        try {
          await widget.repository.atualizarProduto(widget.product.id, {
            'nome': widget.product.nome,
            'descricao': widget.product.descricao,
            'imagem': widget.product.imagem,
            'ativo': active,
          });
          if (mounted) Navigator.pop(context, true);
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Não foi possível atualizar o produto. $error')),
          );
        } finally {
          if (mounted) setState(() => saving = false);
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um preço de venda válido.')),
      );
      return;
    }
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.repository.atualizarProduto(widget.product.id, {
        'nome': widget.product.nome,
        'descricao': widget.product.descricao,
        'imagem': widget.product.imagem,
        'ativo': active,
      });
      await widget.repository.salvarPrecosProduto(widget.product.id, prices);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar os preços. $error')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Alterar preços')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                ProductImage(
                    source: widget.product.imagem, width: 72, height: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.nome,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(widget.product.codigo),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: SwitchListTile.adaptive(
                value: active,
                onChanged:
                    saving ? null : (value) => setState(() => active = value),
                title: const Text('Disponível para venda'),
                subtitle: Text(active
                    ? 'Produto disponível no catálogo.'
                    : 'Sem estoque: produto oculto dos clientes até reativar.'),
              ),
            ),
            const SizedBox(height: 12),
            ...rows.indexed.map((e) => priceCard(e.$1, e.$2)),
            OutlinedButton.icon(
              onPressed: () => setState(() => rows.add(PriceRow())),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar unidade e preço'),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Salvando...' : 'Salvar preços'),
            ),
          ],
        ),
      );
  Widget priceCard(int i, PriceRow r) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: r.unit,
                decoration: const InputDecoration(labelText: 'Unidade'),
                items: const [
                  ('UNIDADE', '1 unidade'),
                  ('CAIXA', '1 caixa'),
                  ('MEIA_CAIXA', '½ caixa'),
                  ('KG', '1 kg'),
                  ('DEZ_KG', '10 kg'),
                ]
                    .map(
                      (x) => DropdownMenuItem(value: x.$1, child: Text(x.$2)),
                    )
                    .toList(),
                onChanged: (v) => r.unit = v!,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: r.buy,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Compra'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: r.sell,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Venda'),
                    ),
                  ),
                ],
              ),
              if (rows.length > 1)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() => rows.removeAt(i)),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remover'),
                  ),
                ),
            ],
          ),
        ),
      );
}

class PriceRow {
  PriceRow({this.id = 0, this.unit = 'KG', String buy = '', String sell = ''})
      : buy = TextEditingController(text: buy),
        sell = TextEditingController(text: sell);
  factory PriceRow.from(PrecoProduto p) => PriceRow(
        id: p.id,
        unit: p.unidade,
        buy: p.precoCompra.toStringAsFixed(2),
        sell: p.precoVenda.toStringAsFixed(2),
      );
  final int id;
  String unit;
  final TextEditingController buy, sell;
}

class CustomerOrderScreen extends StatefulWidget {
  const CustomerOrderScreen({
    super.key,
    required this.repository,
    required this.cliente,
  });
  final HortiRepository repository;
  final Cliente cliente;
  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

class _CustomerOrderScreenState extends State<CustomerOrderScreen> {
  late Future<List<Produto>> future = widget.repository.listarProdutos();
  final items = <ItemCarrinho>[];
  final selected = <int, PrecoProduto>{};
  bool sending = false;
  int qty(Produto p, PrecoProduto pr) => items
      .where((i) => i.produto.id == p.id && i.preco.id == pr.id)
      .fold(0, (n, i) => n + i.quantidade);
  void update(Produto p, PrecoProduto pr, int d) {
    final x = items.indexWhere(
      (i) => i.produto.id == p.id && i.preco.id == pr.id,
    );
    setState(() {
      if (x < 0 && d > 0) {
        items.add(ItemCarrinho(produto: p, preco: pr));
      } else if (x >= 0) {
        items[x].quantidade += d;
        if (items[x].quantidade <= 0) items.removeAt(x);
      }
    });
  }

  Future<void> finish() async {
    if (sending) return;
    setState(() => sending = true);
    try {
      await widget.repository.criarPedidoParaCliente(widget.cliente.id, items);
    } catch (error) {
      if (mounted) {
        setState(() => sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Não foi possível confirmar o pedido. $error')),
        );
      }
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: HortiColors.green,
          size: 48,
        ),
        title: const Text('Pedido solicitado!'),
        content: Text('Pedido criado em nome de ${widget.cliente.nome}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Novo pedido')),
        body: FutureBuilder<List<Produto>>(
          future: future,
          builder: (_, s) {
            if (s.hasError) {
              return _ProductLoadError(
                  onRetry: () => setState(
                      () => future = widget.repository.listarProdutos()));
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final products = s.data!.where((p) => p.precos.isNotEmpty).toList();
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  color: HortiColors.lightGreen,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PEDIDO PARA',
                        style: TextStyle(
                          fontSize: 11,
                          color: HortiColors.green,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        widget.cliente.nome,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(widget.cliente.cnpj),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: products.map((p) {
                      final pr = selected[p.id] ?? p.precos.first;
                      final n = qty(p, pr);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ProductImage(
                                  source: p.imagem, width: 62, height: 62),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.nome,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      money(pr.precoVenda),
                                      style: const TextStyle(
                                        color: HortiColors.green,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    DropdownButtonHideUnderline(
                                      child: DropdownButton<PrecoProduto>(
                                        isDense: true,
                                        value: pr,
                                        items: p.precos
                                            .map(
                                              (x) => DropdownMenuItem(
                                                value: x,
                                                child: Text(
                                                  unitLabel(x.unidade),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (v) =>
                                            setState(() => selected[p.id] = v!),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filledTonal(
                                onPressed:
                                    n == 0 ? null : () => update(p, pr, -1),
                                icon: const Icon(Icons.remove),
                              ),
                              SizedBox(
                                width: 20,
                                child: Text('$n', textAlign: TextAlign.center),
                              ),
                              IconButton.filled(
                                onPressed: () => update(p, pr, 1),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (items.isNotEmpty)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: FilledButton.icon(
                        onPressed: sending ? null : finish,
                        icon: const Icon(Icons.receipt_long),
                        label: Text(
                          'Solicitar pedido • ${money(items.fold(0, (t, i) => t + i.total))}',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

class AdminProfile extends StatefulWidget {
  const AdminProfile({
    super.key,
    required this.controller,
    required this.onLogout,
  });
  final AppController controller;
  final VoidCallback onLogout;
  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Administrador',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HortiColors.green,
                    child:
                        Icon(Icons.admin_panel_settings, color: Colors.white),
                  ),
                  title: Text(widget.controller.usuario?.nome ?? ''),
                  subtitle: Text(widget.controller.usuario?.email ?? ''),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final updated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditAdminProfileScreen(
                          controller: widget.controller,
                        ),
                      ),
                    );
                    if (updated == true && mounted) setState(() {});
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HortiColors.lightGreen,
                    child:
                        Icon(Icons.groups_outlined, color: HortiColors.green),
                  ),
                  title: const Text('Clientes',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle:
                      const Text('Gerencie cadastros e bloqueios de vendas'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminCustomerManagementScreen(
                        repository: widget.controller.repository,
                      ),
                    ),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: HortiColors.lightGreen,
                    child: Icon(Icons.notifications_outlined,
                        color: HortiColors.green),
                  ),
                  title: const Text('Notificações',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('Novos pedidos e avisos do sistema'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminNotifications(
                          repository: widget.controller.repository),
                    ),
                  ),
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

class EditAdminProfileScreen extends StatefulWidget {
  const EditAdminProfileScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<EditAdminProfileScreen> createState() => _EditAdminProfileScreenState();
}

class _EditAdminProfileScreenState extends State<EditAdminProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  late Future<Usuario> _profileFuture;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.controller.obterPerfilAdministrador();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  void _load(Usuario user) {
    if (_loaded) return;
    _name.text = user.nome;
    _email.text = user.email;
    _loaded = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.controller.atualizarPerfilAdministrador({
        'nome': _name.text.trim(),
        'email': _email.text.trim(),
        'senha': _password.text.isEmpty ? null : _password.text,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Editar cadastro')),
        body: FutureBuilder<Usuario>(
          future: _profileFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                  child: Text('Não foi possível carregar seus dados.'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            _load(snapshot.data!);
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Dados de acesso',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nome'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe seu nome.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textCapitalization: TextCapitalization.none,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                    validator: (value) => value == null || !value.contains('@')
                        ? 'Informe um e-mail válido.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Nova senha'),
                    validator: (value) =>
                        value != null && value.isNotEmpty && value.length < 6
                            ? 'A senha deve ter pelo menos 6 caracteres.'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordConfirmation,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Confirmar nova senha'),
                    validator: (value) =>
                        _password.text.isNotEmpty && value != _password.text
                            ? 'As senhas não conferem.'
                            : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Salvando...' : 'Salvar alterações'),
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class AdminCustomerManagementScreen extends StatefulWidget {
  const AdminCustomerManagementScreen({
    super.key,
    required this.repository,
  });
  final HortiRepository repository;

  @override
  State<AdminCustomerManagementScreen> createState() =>
      _AdminCustomerManagementScreenState();
}

class _AdminCustomerManagementScreenState
    extends State<AdminCustomerManagementScreen> {
  late Future<List<Cliente>> _customers;
  final _updating = <int>{};

  @override
  void initState() {
    super.initState();
    _customers = widget.repository.listarClientes();
  }

  Future<void> _toggleSales(Cliente customer, bool blocked) async {
    setState(() => _updating.add(customer.id));
    try {
      await widget.repository.bloquearVendasCliente(customer.id, blocked);
      _customers = widget.repository.listarClientes();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ));
      }
    } finally {
      if (mounted) setState(() => _updating.remove(customer.id));
    }
  }

  Future<void> _editCustomer(Cliente customer) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditCustomerDataScreen(
          repository: widget.repository,
          customer: customer,
        ),
      ),
    );
    if (updated == true && mounted) {
      setState(() => _customers = widget.repository.listarClientes());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Gerenciar clientes')),
        body: FutureBuilder<List<Cliente>>(
          future: _customers,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Não foi possível carregar os clientes.'),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: () => setState(() =>
                            _customers = widget.repository.listarClientes()),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final customer = snapshot.data![index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      ListTile(
                        onTap: () => _editCustomer(customer),
                        leading: const CircleAvatar(
                          backgroundColor: HortiColors.lightGreen,
                          child: Icon(Icons.storefront_outlined,
                              color: HortiColors.green),
                        ),
                        title: Text(customer.nome,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                            '${customer.email}\n${customer.telefone.isEmpty ? customer.cidade : '${customer.telefone} • ${customer.cidade}'}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.edit_outlined),
                      ),
                      SwitchListTile(
                        value: customer.vendasBloqueadas,
                        onChanged: _updating.contains(customer.id)
                            ? null
                            : (value) => _toggleSales(customer, value),
                        title: const Text('Bloquear vendas'),
                        subtitle: Text(customer.vendasBloqueadas
                            ? 'Este cliente não pode fazer pedidos.'
                            : 'Vendas liberadas para este cliente.'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      );
}

class EditCustomerDataScreen extends StatefulWidget {
  const EditCustomerDataScreen({
    super.key,
    required this.repository,
    required this.customer,
  });
  final HortiRepository repository;
  final Cliente customer;

  @override
  State<EditCustomerDataScreen> createState() => _EditCustomerDataScreenState();
}

class _EditCustomerDataScreenState extends State<EditCustomerDataScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _cnpj;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.customer.nome);
    _email = TextEditingController(text: widget.customer.email);
    _cnpj = TextEditingController(text: widget.customer.cnpj);
    _phone = TextEditingController(text: widget.customer.telefone);
    _city = TextEditingController(text: widget.customer.cidade);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _cnpj.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.atualizarCliente(widget.customer.id, {
        'nome': _name.text.trim(),
        'email': _email.text.trim(),
        'cnpj': _cnpj.text.trim(),
        'telefone': _phone.text.trim(),
        'cidade': _city.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Editar cliente')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Razão social'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe a razão social.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textCapitalization: TextCapitalization.none,
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: (value) => value == null || !value.contains('@')
                    ? 'Informe um e-mail válido.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cnpj,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'CNPJ'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe o CNPJ.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefone'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe o telefone.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _city,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Cidade'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Informe a cidade.'
                    : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Salvando...' : 'Salvar alterações'),
              ),
            ],
          ),
        ),
      );
}

class AdminNotifications extends StatefulWidget {
  const AdminNotifications({super.key, required this.repository});
  final HortiRepository repository;

  @override
  State<AdminNotifications> createState() => _AdminNotificationsState();
}

class _AdminNotificationsState extends State<AdminNotifications> {
  late Future<List<NotificacaoPedido>> notifications =
      widget.repository.listarNotificacoesAdmin();

  Future<void> reload() async {
    final next = widget.repository.listarNotificacoesAdmin();
    setState(() => notifications = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notificações')),
        body: FutureBuilder<List<NotificacaoPedido>>(
          future: notifications,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text('Não foi possível carregar: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.isEmpty) {
              return const Center(
                  child: Text('Nenhuma notificação por enquanto.'));
            }
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final notice = snapshot.data![index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications,
                          color: HortiColors.green),
                      title: Text(
                          notice.titulo ?? orderStatusLabel(notice.status),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(notice.mensagem ?? orderDate(notice.data)),
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
}

class _ProductLoadError extends StatelessWidget {
  const _ProductLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Não foi possível carregar os produtos.'),
            TextButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
}
