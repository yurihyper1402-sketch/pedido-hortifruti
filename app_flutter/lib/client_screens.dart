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
                  (p) => '${p.codigo} ${p.nome}'.toLowerCase().contains(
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

class ClientProfile extends StatelessWidget {
  const ClientProfile({
    super.key,
    required this.controller,
    required this.onLogout,
  });
  final AppController controller;
  final VoidCallback onLogout;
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
                  leading: const CircleAvatar(
                    backgroundColor: HortiColors.green,
                    child: Icon(Icons.storefront, color: Colors.white),
                  ),
                  title: Text(controller.usuario?.nome ?? ''),
                  subtitle: Text(controller.usuario?.email ?? ''),
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () async {
                  await controller.logout();
                  onLogout();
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
