import 'package:flutter/material.dart';

import 'models.dart';
import 'theme.dart';

String orderStatusLabel(String status) => switch (status) {
      'REALIZADO' => 'Pedido feito',
      'EM_SEPARACAO' => 'Em separação',
      'ENVIADO' => 'Pedido a caminho',
      'ENTREGUE' => 'Entregue',
      'CANCELADO' => 'Cancelado',
      'PAGO' => 'Pago',
      'PAGAMENTO_EM_ATRASO' => 'Pagamento em atraso',
      _ => status.replaceAll('_', ' '),
    };

IconData orderStatusIcon(String status) => switch (status) {
      'REALIZADO' => Icons.receipt_long_outlined,
      'EM_SEPARACAO' => Icons.inventory_2_outlined,
      'ENVIADO' => Icons.local_shipping_outlined,
      'ENTREGUE' => Icons.check_circle_outline,
      'CANCELADO' => Icons.cancel_outlined,
      'PAGO' => Icons.paid_outlined,
      'PAGAMENTO_EM_ATRASO' => Icons.warning_amber_rounded,
      _ => Icons.notifications_none,
    };

String orderDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.footer});

  final Pedido order;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Card(
        color: order.id.isEven ? const Color(0xFFF1F3F2) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: HortiColors.lightGreen,
                    child: Icon(orderStatusIcon(order.status),
                        color: HortiColors.green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pedido #${order.id}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w900)),
                        Text(orderDate(order.dataPedido),
                            style: const TextStyle(
                                color: HortiColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Text(orderStatusLabel(order.status),
                      style: const TextStyle(
                          color: HortiColors.green,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const Divider(height: 24),
              for (final item in order.itens)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${item.quantidade.toStringAsFixed(item.quantidade % 1 == 0 ? 0 : 2)} × ${item.nome} (${unitLabel(item.unidade)})'),
                      ),
                      Text(money(item.valorTotal)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(
                      child: Text('Total',
                          style: TextStyle(fontWeight: FontWeight.w800))),
                  Text(money(order.valorTotal),
                      style: const TextStyle(
                          color: HortiColors.green,
                          fontWeight: FontWeight.w900)),
                ],
              ),
              if (footer != null) ...[
                const SizedBox(height: 12),
                footer!,
              ],
            ],
          ),
        ),
      );
}
