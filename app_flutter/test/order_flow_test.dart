import 'package:flutter_test/flutter_test.dart';
import 'package:pedido_hortifruti/models.dart';
import 'package:pedido_hortifruti/repository.dart';

void main() {
  test('novo produto recebe o próximo código automaticamente', () async {
    final repository = DemoRepository();
    await repository.salvarProduto({
      'nome': 'Abacate',
      'descricao': 'Fresco',
    });
    final product = (await repository.listarProdutos()).last;
    expect(product.codigo, '7');
    expect(product.id, 7);
    await repository.atualizarProduto(product.id, {
      'nome': 'Abacate maduro',
      'descricao': 'Fresco',
    });
    expect((await repository.listarProdutos()).last.codigo, '7');
  });

  test('histórico é filtrado por cliente e status gera notificação', () async {
    final repository = DemoRepository();
    final product = (await repository.listarProdutos()).first;
    final item = ItemCarrinho(
        produto: product, preco: product.precos.first, quantidade: 2);

    await repository.criarPedidoParaCliente(2, [item]);
    await repository.criarPedidoParaCliente(3, [item]);
    final clientOrders = await repository.listarPedidosCliente();
    expect(clientOrders, hasLength(1));
    expect(clientOrders.single.clienteId, 2);
    expect(clientOrders.single.itens.single.quantidade, 2);
    expect(await repository.listarPedidosDoCliente(3), hasLength(1));
    expect(await repository.listarNotificacoes(), hasLength(1));

    await repository.atualizarStatusPedido(clientOrders.single.id, 'ENVIADO');
    expect((await repository.listarPedidosCliente()).single.status, 'ENVIADO');
    final notifications = await repository.listarNotificacoes();
    expect(notifications, hasLength(2));
    expect(notifications.first.status, 'ENVIADO');
  });

  test('novos preços substituem a tabela atual e notificam o cliente',
      () async {
    final repository = DemoRepository();
    final product = (await repository.listarProdutos()).first;

    await repository.salvarPrecosProduto(product.id, [
      const PrecoProduto(
        id: 99,
        unidade: 'KG',
        precoCompra: 4,
        precoVenda: 6,
      ),
    ]);

    final updated = (await repository.listarProdutos())
        .firstWhere((item) => item.id == product.id);
    expect(updated.precos, hasLength(1));
    expect(updated.precos.single.precoVenda, 6);
    expect(
      (await repository.listarNotificacoes())
          .any((notice) => notice.status == 'NOVA_TABELA_PRECOS'),
      isTrue,
    );
  });

  test('pedido em atraso bloqueia uma nova compra', () async {
    final repository = DemoRepository();
    final product = (await repository.listarProdutos()).first;
    final item = ItemCarrinho(
      produto: product,
      preco: product.precos.first,
      quantidade: 1,
    );

    await repository.criarPedidoParaCliente(2, [item]);
    final order = (await repository.listarPedidosCliente()).single;
    await repository.atualizarStatusPedido(
      order.id,
      'PAGAMENTO_EM_ATRASO',
    );

    expect((await repository.verificarBloqueioVenda()).bloqueado, isTrue);
    expect(
      () => repository.criarPedidoParaCliente(2, [item]),
      throwsA(isA<StateError>()),
    );
  });

  test('novo pedido gera aviso administrativo', () async {
    final repository = DemoRepository();
    final product = (await repository.listarProdutos()).first;
    final item = ItemCarrinho(
      produto: product,
      preco: product.precos.first,
      quantidade: 1,
    );

    await repository.criarPedidoParaCliente(2, [item]);

    final notices = await repository.listarNotificacoesAdmin();
    expect(notices.single.status, 'NOVO_PEDIDO');
    expect(notices.single.mensagem, contains('pedido #'));
  });
}
