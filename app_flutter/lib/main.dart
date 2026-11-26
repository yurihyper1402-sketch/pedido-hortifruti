import 'package:flutter/material.dart';

import 'admin_screens.dart';
import 'auth_screens.dart';
import 'client_screens.dart';
import 'models.dart';
import 'repository.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HortiApp());
}

class HortiApp extends StatefulWidget {
  const HortiApp({super.key});
  @override
  State<HortiApp> createState() => _HortiAppState();
}

class _HortiAppState extends State<HortiApp> {
  final controller = AppController();
  bool splash = true;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pedido de Hortifrúti',
        debugShowCheckedModeBanner: false,
        theme: buildHortiTheme(),
        home: splash
            ? SplashScreen(onFinished: () => setState(() => splash = false))
            : controller.usuario == null
                ? LoginScreen(
                    controller: controller,
                    onAuthenticated: (_) => setState(() {}),
                  )
                : controller.usuario!.perfil == PerfilUsuario.administrador
                    ? AdminShell(
                        controller: controller, onLogout: () => setState(() {}))
                    : ClientShell(
                        controller: controller,
                        onLogout: () => setState(() {})),
      );
}
