import 'package:flutter/material.dart';

import 'models.dart';
import 'order_widgets.dart';
import 'repository.dart';
import 'theme.dart';

class AdminOrderHistory extends StatefulWidget {
  const AdminOrderHistory({super.key, required this.repository});
  final HortiRepository repository;

  @override
  State<AdminOrderHistory> createState() => _AdminOrderHistoryState();
}

class _AdminOrderHistoryState extends State<AdminOrderHistory> {
  late Future<List<Cliente>> clients = widget.repository.listarClientes();
  String search = '';

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Text('Histórico de compras',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Selecione um cliente para ver seus pedidos.',
                  style: TextStyle(color: HortiColors.muted)),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                onChanged: (value) => setState(() => search = value),
                decoration: const InputDecoration(
                    hintText: 'Buscar cliente', prefixIcon: Icon(Icons.search)),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Cliente>>(
                future: clients,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                        child: Text(
                            'Não foi possível carregar os clientes: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final filtered = snapshot.data!
                      .where((client) => '${client.nome} ${client.cnpj}'
                          .toLowerCase()
                          .contains(search.toLowerCase()))
                      .toList();
                  if (filtered.isEmpty) {
                    return const Center(
                        child: Text('Nenhum cliente encontrado.'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final client = filtered[i];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: HortiColors.lightGreen,
                            child: Icon(Icons.storefront,
                                color: HortiColors.green),
                          ),
                          title: Text(client.nome,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(client.cnpj),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CustomerOrderHistory(
                                        repository: widget.repository,
                                        client: client,
                                      ))),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class CustomerOrderHistory extends StatefulWidget {
  const CustomerOrderHistory(
      {super.key, required this.repository, required this.client});
  final HortiRepository repository;
  final Cliente client;

  @override
  State<CustomerOrderHistory> createState() => _CustomerOrderHistoryState();
}

class _CustomerOrderHistoryState extends State<CustomerOrderHistory> {
  late Future<List<Pedido>> orders =
      widget.repository.listarPedidosDoCliente(widget.client.id);
  final changing = <int>{};

  Future<void> reload() async {
    final next = widget.repository.listarPedidosDoCliente(widget.client.id);
    setState(() => orders = next);
    await next;
  }

  Future<void> changeStatus(Pedido order, String status) async {
    setState(() => changing.add(order.id));
    try {
      await widget.repository.atualizarStatusPedido(order.id, status);
      await reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Não foi possível atualizar o pedido: $error')));
      }
    } finally {
      if (mounted) setState(() => changing.remove(order.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.client.nome)),
        body: FutureBuilder<List<Pedido>>(
          future: orders,
          builder: (_, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text(
                      'Não foi possível carregar os pedidos: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.isEmpty) {
              return const Center(
                  child: Text('Este cliente ainda não possui pedidos.'));
            }
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: snapshot.data!.length,
                itemBuilder: (_, i) {
                  final order = snapshot.data![i];
                  return OrderCard(
                    order: order,
                    footer: DropdownButtonFormField<String>(
                      initialValue: order.status,
                      decoration: const InputDecoration(
                          labelText: 'Situação do pedido',
                          prefixIcon: Icon(Icons.local_shipping_outlined)),
                      items: const [
                        'REALIZADO',
                        'EM_SEPARACAO',
                        'ENVIADO',
                        'ENTREGUE',
                        'PAGO',
                        'PAGAMENTO_EM_ATRASO',
                        'CANCELADO',
                      ]
                          .map((status) => DropdownMenuItem(
                                value: status,
                                child: Text(orderStatusLabel(status)),
                              ))
                          .toList(),
                      onChanged: changing.contains(order.id)
                          ? null
                          : (status) {
                              if (status != null && status != order.status) {
                                changeStatus(order, status);
                              }
                            },
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
}
