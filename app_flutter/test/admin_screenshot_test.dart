import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pedido_hortifruti/admin_screens.dart';
import 'package:pedido_hortifruti/models.dart';
import 'package:pedido_hortifruti/repository.dart';
import 'package:pedido_hortifruti/theme.dart';

void main() {
  testWidgets('gera a tela inicial administrativa', (tester) async {
    Future<void> loadFont(String family, String path) async {
      final bytes = Uint8List.fromList(File(path).readAsBytesSync());
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }

    await loadFont('Arial', r'C:\Windows\Fonts\arial.ttf');
    await loadFont('MaterialIcons',
        r'C:\dev\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf');
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = AppController()
      ..usuario = const Usuario(
        id: 1,
        nome: 'Administrador Horti',
        email: 'admin@horti.com',
        perfil: PerfilUsuario.administrador,
        ativo: true,
      );
    final theme = buildHortiTheme();

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'Arial'),
        primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: 'Arial'),
      ),
      home: AdminShell(controller: controller, onLogout: () {}),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(AdminShell),
      matchesGoldenFile('goldens/tela_admin.png'),
    );
  });
}
