import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pedido_hortifruti/client_screens.dart';
import 'package:pedido_hortifruti/models.dart';
import 'package:pedido_hortifruti/repository.dart';
import 'package:pedido_hortifruti/theme.dart';

void main() {
  testWidgets('cliente navega por carrinho, pedidos e notificações',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = AppController()
      ..usuario = const Usuario(
        id: 2,
        nome: 'Mercado Brusque',
        email: 'cliente@horti.com',
        perfil: PerfilUsuario.cliente,
        ativo: true,
      );
    await tester.pumpWidget(MaterialApp(
      theme: buildHortiTheme(),
      home: ClientShell(controller: controller, onLogout: () {}),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Carrinho').last);
    await tester.pumpAndSettle();
    expect(find.text('Meu carrinho'), findsOneWidget);
    expect(find.text('Seu carrinho está vazio.'), findsOneWidget);

    await tester.tap(find.text('Pedidos').last);
    await tester.pumpAndSettle();
    expect(find.text('Meus pedidos'), findsOneWidget);

    await tester.tap(find.text('Avisos').last);
    await tester.pumpAndSettle();
    expect(find.text('Notificações'), findsOneWidget);
  });
}
