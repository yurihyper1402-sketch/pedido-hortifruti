import 'package:flutter/material.dart';

import 'models.dart';
import 'order_widgets.dart';
import 'product_image.dart';
import 'repository.dart';
import 'theme.dart';

class ClientCart extends StatefulWidget {
  const ClientCart(
      {super.key, required this.controller, required this.onOrderPlaced});

  final AppController controller;
  final VoidCallback onOrderPlaced;

  @override
  State<ClientCart> createState() => _ClientCartState();
}

class _ClientCartState extends State<ClientCart> {
  bool sending = false;
  EnderecoEntrega? address;
  bool addressFailed = false;

  @override
  void initState() {
    super.initState();
    loadAddress();
  }

  Future<void> loadAddress() async {
    try {
      final value = await widget.controller.repository.obterEnderecoEntrega();
      if (mounted) setState(() => address = value);
    } catch (_) {
      if (mounted) setState(() => addressFailed = true);
    }
  }

  Future<void> editAddress() async {
    final current = address;
    if (current == null) return;
    final street = TextEditingController(text: current.rua);
    final number = TextEditingController(text: current.numero);
    final complement = TextEditingController(text: current.complemento);
    final district = TextEditingController(text: current.bairro);
    final city = TextEditingController(text: current.cidade);
    final zip = TextEditingController(text: current.cep);
    final updated = await showDialog<EnderecoEntrega>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Endereço de entrega'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: street,
                  decoration: const InputDecoration(labelText: 'Rua')),
              const SizedBox(height: 12),
              TextField(
                  controller: number,
                  decoration: const InputDecoration(labelText: 'Número')),
              const SizedBox(height: 12),
              TextField(
                  controller: complement,
                  decoration: const InputDecoration(labelText: 'Complemento')),
              const SizedBox(height: 12),
              TextField(
                  controller: district,
                  decoration: const InputDecoration(labelText: 'Bairro')),
              const SizedBox(height: 12),
              TextField(
                  controller: city,
                  decoration: const InputDecoration(labelText: 'Cidade')),
              const SizedBox(height: 12),
              TextField(
                  controller: zip,
                  decoration: const InputDecoration(labelText: 'CEP')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if ([street, number, district, city, zip]
                  .any((field) => field.text.trim().isEmpty)) {
                return;
              }
              Navigator.pop(
                context,
                EnderecoEntrega(
                  rua: street.text.trim(),
                  numero: number.text.trim(),
                  complemento: complement.text.trim(),
                  bairro: district.text.trim(),
                  cidade: city.text.trim(),
                  cep: zip.text.trim(),
                ),
              );
            },
            child: const Text('Confirmar endereço'),
          ),
        ],
      ),
    );
    if (updated != null && mounted) setState(() => address = updated);
  }

  Future<void> checkout() async {
    if (sending ||
        widget.controller.carrinho.isEmpty ||
        widget.controller.bloqueioVenda.bloqueado) {
      return;
    }
    setState(() => sending = true);
    try {
      await widget.controller.repository.criarPedidoParaCliente(
        widget.controller.usuario!.id,
        widget.controller.carrinho
            .map((item) => ItemCarrinho(
                  produto: item.produto,
                  preco: item.preco,
                  quantidade: item.quantidade,
                ))
            .toList(),
        endereco: address,
      );
      widget.controller.carrinho.clear();
      if (!mounted) return;
      setState(() => sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pedido realizado com sucesso!')),
      );
      widget.onOrderPlaced();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível enviar o pedido: $error')),
      );
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.carrinho;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 4),
            child: Text('Meu carrinho',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Confira os produtos antes de fazer seu pedido.',
                style: TextStyle(color: HortiColors.muted)),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Seu carrinho está vazio.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: items.length,
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ProductImage(
                                  source: item.produto.imagem,
                                  width: 62,
                                  height: 62),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.produto.nome,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(unitLabel(item.preco.unidade),
                                        style: const TextStyle(
                                            color: HortiColors.muted)),
                                    Text(money(item.total),
                                        style: const TextStyle(
                                            color: HortiColors.green,
                                            fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                              IconButton.filledTonal(
                                onPressed: sending
                                    ? null
                                    : () => setState(() {
                                          item.quantidade--;
                                          if (item.quantidade == 0) {
                                            items.remove(item);
                                          }
                                        }),
                                icon: const Icon(Icons.remove),
                              ),
                              SizedBox(
                                  width: 24,
                                  child: Text('${item.quantidade}',
                                      textAlign: TextAlign.center)),
                              IconButton.filled(
                                onPressed: sending
                                    ? null
                                    : () => setState(() => item.quantidade++),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Total',
                            style: TextStyle(fontWeight: FontWeight.w800))),
                    Text(money(widget.controller.totalCarrinho),
                        style: const TextStyle(
                            fontSize: 18,
                            color: HortiColors.green,
                            fontWeight: FontWeight.w900)),
                  ]),
                  const SizedBox(height: 10),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.location_on_outlined,
                          color: HortiColors.green),
                      title: const Text('Endereço de entrega',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(address?.resumo ??
                          (addressFailed
                              ? 'Não foi possível carregar o endereço.'
                              : 'Carregando endereço...')),
                      trailing: addressFailed
                          ? TextButton(
                              onPressed: () {
                                setState(() => addressFailed = false);
                                loadAddress();
                              },
                              child: const Text('Tentar novamente'),
                            )
                          : TextButton(
                              onPressed: address == null || sending
                                  ? null
                                  : editAddress,
                              child: const Text('Trocar'),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: sending ||
                            address == null ||
                            widget.controller.bloqueioVenda.bloqueado
                        ? null
                        : checkout,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(sending ? 'Enviando...' : 'Finalizar pedido'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ClientOrders extends StatefulWidget {
  const ClientOrders({super.key, required this.repository});
  final HortiRepository repository;

  @override
  State<ClientOrders> createState() => _ClientOrdersState();
}

class _ClientOrdersState extends State<ClientOrders> {
  late Future<List<Pedido>> future = widget.repository.listarPedidosCliente();

  Future<void> reload() async {
    final next = widget.repository.listarPedidosCliente();
    setState(() => future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Text('Meus pedidos',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Acompanhe seus pedidos e compras anteriores.',
                  style: TextStyle(color: HortiColors.muted)),
            ),
            Expanded(
              child: FutureBuilder<List<Pedido>>(
                future: future,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(
                            'Não foi possível carregar os pedidos: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final orders = snapshot.data!;
                  if (orders.isEmpty) {
                    return const Center(
                        child: Text('Você ainda não fez nenhum pedido.'));
                  }
                  return RefreshIndicator(
                    onRefresh: reload,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: orders.length,
                      itemBuilder: (_, i) => OrderCard(order: orders[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class ClientNotifications extends StatefulWidget {
  const ClientNotifications({super.key, required this.repository});
  final HortiRepository repository;

  @override
  State<ClientNotifications> createState() => _ClientNotificationsState();
}

class _ClientNotificationsState extends State<ClientNotifications> {
  late Future<List<NotificacaoPedido>> future =
      widget.repository.listarNotificacoes();

  Future<void> reload() async {
    final next = widget.repository.listarNotificacoes();
    setState(() => future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Text('Notificações',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Atualizações sobre seus pedidos.',
                  style: TextStyle(color: HortiColors.muted)),
            ),
            Expanded(
              child: FutureBuilder<List<NotificacaoPedido>>(
                future: future,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(
                            'Não foi possível carregar as notificações: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final notifications = snapshot.data!;
                  if (notifications.isEmpty) {
                    return const Center(
                        child: Text('Nenhuma notificação por enquanto.'));
                  }
                  return RefreshIndicator(
                    onRefresh: reload,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: notifications.length,
                      itemBuilder: (_, i) {
                        final notice = notifications[i];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: CircleAvatar(
                              backgroundColor: HortiColors.lightGreen,
                              child: Icon(orderStatusIcon(notice.status),
                                  color: HortiColors.green),
                            ),
                            title: Text(
                                notice.titulo ??
                                    orderStatusLabel(notice.status),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            subtitle: Text(notice.mensagem ??
                                'Pedido #${notice.pedidoId} • ${orderDate(notice.data)}'),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}
