import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pedido_hortifruti/admin_screens.dart';
import 'package:pedido_hortifruti/main.dart';
import 'package:pedido_hortifruti/models.dart';
import 'package:pedido_hortifruti/repository.dart';
import 'package:pedido_hortifruti/theme.dart';

void main() {
  testWidgets('aplicativo abre com a marca Horti', (tester) async {
    await tester.pumpWidget(const HortiApp());
    expect(find.text('horti'), findsOneWidget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Entrar'), findsWidgets);
  });

  testWidgets('catálogo permite tentar novamente após falha', (tester) async {
    final repository = FailingRepository();
    await tester.pumpWidget(MaterialApp(
      theme: buildHortiTheme(),
      home: Scaffold(body: AdminProducts(repository: repository)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar os produtos.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(repository.productRequests, 2);
    expect(find.text('Novo produto'), findsOneWidget);
  });

  testWidgets('falha ao salvar preços libera o botão', (tester) async {
    final product = (await DemoRepository().listarProdutos()).first;
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: buildHortiTheme(),
      home: PriceEditor(repository: FailingRepository(), product: product),
    ));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Salvar preços');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.textContaining('Não foi possível salvar os preços.'),
        findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });
}

class FailingRepository extends DemoRepository {
  int productRequests = 0;

  @override
  Future<List<Produto>> listarProdutos() async {
    productRequests++;
    if (productRequests == 1) throw StateError('Catálogo indisponível');
    return super.listarProdutos();
  }

  @override
  Future<void> salvarPrecosProduto(int produtoId, List<PrecoProduto> precos) {
    return Future.error(StateError('Falha ao salvar preços'));
  }
}
