import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'admin_screens.dart';
import 'auth_screens.dart';
import 'client_screens.dart';
import 'models.dart';
import 'repository.dart';
import 'theme.dart';

final ValueNotifier<FlutterErrorDetails?> _startupFailure =
    ValueNotifier<FlutterErrorDetails?>(null);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _startupFailure.value = details;
  };
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    _startupFailure.value = FlutterErrorDetails(
      exception: error,
      stack: stack,
    );
    return true;
  };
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
        builder: (context, child) =>
            ValueListenableBuilder<FlutterErrorDetails?>(
          valueListenable: _startupFailure,
          builder: (context, failure, _) {
            if (failure == null) return child ?? const SizedBox.shrink();
            return _StartupFailureScreen(
              failure: failure,
              onRetry: () {
                _startupFailure.value = null;
                runApp(const HortiApp());
              },
            );
          },
        ),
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

class _StartupFailureScreen extends StatelessWidget {
  const _StartupFailureScreen({required this.failure, required this.onRetry});

  final FlutterErrorDetails failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HortiColors.canvas,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.red, size: 52),
                  const SizedBox(height: 16),
                  const Text(
                    'Não foi possível abrir o aplicativo',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ocorreu um erro durante a inicialização. Os detalhes abaixo '
                    'ajudam a identificar a causa.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: HortiColors.field,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      failure.exceptionAsString(),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tentar novamente'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
