import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_strings.dart';
import 'core/l10n/language_controller.dart';
import 'core/settings/app_settings.dart';
import 'core/settings/options.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_theme.dart';
import 'features/missions/presentation/viewmodels/missions_view_model.dart';
import 'features/tasks/presentation/pages/quick_page.dart';
import 'features/tasks/presentation/pages/tasks_page.dart';
import 'features/tasks/presentation/viewmodels/quick_mode.dart';
import 'features/tasks/presentation/viewmodels/tasks_view_model.dart';
import 'injection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Ya no se espera Injection.init() aqui: se pinta la app de inmediato
  // y la carga real ocurre dentro de _Bootstrap, con una pantalla propia
  // en vez de depender del splash nativo (que se ve negro liso).
  runApp(const TodoRetroApp());
}

class TodoRetroApp extends StatelessWidget {
  const TodoRetroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pendientes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.from(AppPalettes.wii),
      home: const _Bootstrap(),
    );
  }
}

/// Pantalla minima que se ve mientras Injection.init() resuelve
/// SharedPreferences. Usa la paleta por defecto porque el tema real
/// todavia no esta disponible en este punto.
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<void> _ready = Injection.init();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingScreen();
        }
        return MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: Injection.settings),
            ChangeNotifierProvider(
              create: (_) => Injection.createThemeController(),
            ),
            ChangeNotifierProvider(create: (_) => Injection.createQuickMode()),
            ChangeNotifierProvider(
              create: (_) => Injection.createLanguageController(),
            ),
            ChangeNotifierProvider(
              create: (_) => Injection.createTasksViewModel()..load(),
            ),
            // Las misiones escuchan a las tareas, por eso van despues.
            ChangeNotifierProvider(
              create: (context) => Injection.createMissionsViewModel(
                context.read<TasksViewModel>(),
              )..load(),
            ),
            ChangeNotifierProvider(
              create: (context) => Injection.createFocusMode(
                context.read<TasksViewModel>(),
                context.read<MissionsViewModel>(),
              ),
            ),
          ],
          child: Builder(
            builder: (context) => MaterialApp(
              title: 'Pendientes',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.from(context.palette),
              localizationsDelegates: [
                AppStringsDelegate(context.watch<LanguageController>().locale),
              ],
              // Se suma el tamano elegido en la app. Tope al tamano de letra del sistema: mas alla de 1.3x las
              // piezas de la interfaz ya no caben y se desbordan.
              builder: (context, child) {
                final media = MediaQuery.of(context);
                final own = context.watch<AppSettings>().pick(Pick.textSize);
                final scale = media.textScaler.scale(1) * own / 100;
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(scale.clamp(0.75, 1.3)),
                  ),
                  child: child!,
                );
              },
              home: const _Home(),
            ),
          ),
        );
      },
    );
  }
}

/// La app normal, o solo el modo rapido mientras este activo.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 600),
    child: context.select<QuickMode, bool>((q) => q.active)
        ? const QuickPage()
        : const TasksPage(),
  );
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    const p = AppPalettes.wii;

    return Scaffold(
      backgroundColor: p.panel,
      body: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            valueColor: AlwaysStoppedAnimation(p.accent),
          ),
        ),
      ),
    );
  }
}
