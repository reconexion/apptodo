import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apps/core/l10n/app_strings.dart';
import 'package:apps/core/audio/sfx_player.dart';
import 'package:apps/core/settings/app_icon.dart';
import 'package:apps/core/settings/app_settings.dart';
import 'package:apps/core/settings/cat_place.dart';
import 'package:apps/core/settings/options.dart';
import 'package:apps/core/theme/app_font.dart';
import 'package:apps/core/theme/theme_controller.dart';
import 'package:apps/features/missions/presentation/viewmodels/missions_view_model.dart';
import 'package:apps/features/missions/presentation/viewmodels/focus_mode.dart';
import 'package:apps/features/missions/presentation/widgets/focus_bar.dart';
import 'package:apps/features/missions/presentation/widgets/missions_sheet.dart';
import 'package:apps/features/tasks/presentation/pages/settings_page.dart';
import 'package:apps/features/tasks/presentation/pages/tasks_page.dart';
import 'package:apps/features/tasks/presentation/viewmodels/tasks_view_model.dart';
import 'package:apps/features/tasks/presentation/pages/quick_page.dart';
import 'package:apps/features/tasks/presentation/viewmodels/quick_mode.dart';
import 'package:apps/features/tasks/presentation/widgets/category_color_sheet.dart';
import 'package:apps/features/tasks/presentation/pages/quick_setup_page.dart';
import 'package:apps/main.dart';

const _tabs = [
  'Esta Semana',
  'Carga Tel',
  'Proyectos de la universidad',
  'Casa',
  'Ejercicio',
  'Compras y pagos',
];

/// SHOTS=carpeta guarda capturas de cada pantalla.
final String? _shots = Platform.environment['SHOTS'];

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shots == null) return;
  final layer = tester.renderObject(find.byType(TodoRetroApp));
  var node = layer;
  while (!node.isRepaintBoundary) {
    node = node.parent!;
  }
  await tester.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final image = await (node.layer! as OffsetLayer).toImage(
      Offset.zero & const Size(1080, 2340),
      pixelRatio: 0.7,
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('los dos idiomas tienen las mismas claves en uso', () {
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('app_strings.dart')) continue;
      for (final m in RegExp(
        r"'((?:msg|mission|missions|settings|add|add_mode|display|empty|no_tabs|search|color|log|task|done|stat|font|cat|quick|focus|category)_[a-z_]+)'",
      ).allMatches(f.readAsStringSync())) {
        used.add(m[1]!);
      }
    }
    for (final m in AddMode.values) {
      used.addAll(['add_mode_${m.name}', 'add_mode_${m.name}_hint']);
    }
    used.addAll([for (final i in AppIcon.values) 'icon_${i.name}']);
    used.addAll([
      for (final f in Flag.values) 'opt_${f.name}',
      for (final p in Pick.values) 'opt_${p.name}',
    ]);
    for (final locale in AppLocale.values) {
      final s = AppStrings(locale);
      for (final p in Pick.values) {
        for (final v in p.choices) {
          expect(p.label(s, v), isNot(matches('^(opt|place)_')));
        }
      }
      expect(used.where((k) => s.t(k) == k), isEmpty, reason: '$locale');
    }
  });

  test('cada icono existe en Android y tiene vista previa', () {
    const main = 'android/app/src/main';
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    final kotlin = File(
      '$main/kotlin/com/example/apps/MainActivity.kt',
    ).readAsStringSync();
    for (final i in AppIcon.values) {
      final res = i == AppIcon.cat ? 'ic_launcher' : 'ic_launcher_${i.name}';
      expect(manifest, contains('".Icon_${i.name}"'));
      expect(manifest, contains('"@mipmap/$res"'));
      expect(kotlin, contains('"${i.name}"'));
      expect(File(i.preview).existsSync(), isTrue);
      expect(File('$main/res/mipmap-anydpi-v26/$res.xml').existsSync(), isTrue);
    }
  });

  testWidgets('cabe en telefonos chicos en todos los temas', (tester) async {
    final audio = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    // Icono: hace de Android.
    var icon = 'cat';
    // Los reproductores usan canales con id aleatorio.
    messenger.allMessagesHandler = (channel, handler, message) {
      if (channel == 'todoapp/icon') {
        const codec = StandardMethodCodec();
        final call = codec.decodeMethodCall(message);
        if (call.method == 'set') icon = call.arguments as String;
        return Future.value(codec.encodeSuccessEnvelope(icon));
      }
      if (!channel.startsWith('xyz.luan/')) return handler?.call(message);
      const codec = StandardMethodCodec();
      audio.add(codec.decodeMethodCall(message));
      return Future.value(codec.encodeSuccessEnvelope(null));
    };
    addTearDown(() => messenger.allMessagesHandler = null);
    for (final (family, files) in [
      ('Nunito', ['Nunito-600', 'Nunito-700', 'Nunito-800']),
      ('VT323', ['VT323-Regular']),
      ('JetBrainsMono', ['JetBrainsMono-Medium', 'JetBrainsMono-Bold']),
      ('IBMPlexMono', ['IBMPlexMono-Medium', 'IBMPlexMono-Bold']),
      ('SpaceMono', ['SpaceMono-Regular', 'SpaceMono-Bold']),
      ('ShareTechMono', ['ShareTechMono-Regular']),
      ('CourierPrime', ['CourierPrime-Regular', 'CourierPrime-Bold']),
      ('PirataOne', ['PirataOne-Regular']),
      ('FiraMono', ['FiraMono-Medium']),
      ('PressStart2P', ['PressStart2P-Regular']),
      ('Silkscreen', ['Silkscreen-Regular']),
      ('SpecialElite', ['SpecialElite-Regular']),
      ('Audiowide', ['Audiowide-Regular']),
      ('PatrickHand', ['PatrickHand-Regular']),
      ('ComicNeue', ['ComicNeue-Bold']),
      ('MedievalSharp', ['MedievalSharp']),
      ('Creepster', ['Creepster-Regular']),
      ('Archivo', ['Archivo-SemiBold', 'Archivo-ExtraBold']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await tester.runAsync(loader.load);
    }
    // Solo para las capturas: en Android la pone el sistema.
    final cjk = File('C:/Windows/Fonts/YuGothB.ttc');
    if (_shots != null && cjk.existsSync()) {
      final loader = FontLoader('Noto Sans CJK JP')
        ..addFont(Future.value(ByteData.sublistView(cjk.readAsBytesSync())));
      await tester.runAsync(loader.load);
    }
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await tester.runAsync(icons.load);

    SharedPreferences.setMockInitialValues({
      'todoapp.tabs': jsonEncode([
        for (final (i, n) in _tabs.indexed) {'id': i + 1, 'name': n},
      ]),
      'todoapp.tasks': jsonEncode([
        for (final (i, s) in [
          'Mejorar Pendientes',
          'Ejercicio: banda local del tío Arnold en Chicago',
          'Terminar Hack This Site básico',
          'Comprar leche',
          'Pagar internet',
          'Leer capítulo 4',
          'comprar  leche',
        ].indexed)
          {
            'id': i + 1,
            'text': s,
            'tabIds': [i % 6 + 1, if (i == 1) 3],
            'done': i == 2,
          },
      ]),
      'todoapp.missions': jsonEncode([
        {
          'id': 1,
          'title': 'Semana de exámenes',
          'description': 'Cerrar todo antes del viernes',
          'taskIds': [1, 3, 7],
        },
      ]),
    });

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TodoRetroApp());
    await _settle(tester);

    BuildContext home() => tester.element(find.byType(TasksPage));
    final vm = home().read<TasksViewModel>();
    final theme = home().read<ThemeController>();
    final settings = home().read<AppSettings>();
    final missions = home().read<MissionsViewModel>();

    // Abrir la app no debe vaciar las misiones.
    expect(missions.missions.single.total, 3);

    // Los nombres se ven completos y el campo de agregar esta escondido.
    for (final n in _tabs) {
      final p = tester.renderObject<RenderParagraph>(find.text(n).first);
      expect(p.didExceedMaxLines, isFalse);
    }
    expect(find.text('Añadir'), findsNothing);

    // El efecto suena sin pedir el foco de audio.
    await vm.toggle(4);
    await _settle(tester);
    final ctx = audio.lastWhere((c) => c.method == 'setAudioContext');
    expect(audio.map((c) => c.method), contains('setSourceBytes'));
    expect((ctx.arguments as Map)['audioFocus'], 0);
    await vm.toggle(4);

    // Flechas: dan la vuelta y la del centro abre la lista.
    settings.setPick(Pick.categoryNav, 1);
    vm.selectAll();
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Categoría anterior'));
    await _settle(tester);
    expect(vm.activeTabId, 6);
    await tester.tap(find.bySemanticsLabel('Categoría siguiente'));
    await _settle(tester);
    expect(vm.isAllSelected, isTrue);
    await tester.tap(find.bySemanticsLabel('Categoría siguiente'));
    await _settle(tester);
    expect(vm.activeTabId, 1);
    expect(find.text('Casa'), findsNothing);
    await _shot(tester, 'nav_arrows');
    await tester.tap(find.text('Esta Semana').first);
    await _settle(tester);
    await tester.tap(find.text('Casa'));
    await _settle(tester);
    expect(vm.activeTabId, 4);
    settings.setPick(Pick.categoryNav, 2);
    await _settle(tester);
    await _shot(tester, 'nav_both');
    settings.setPick(Pick.categoryNav, 0);

    // Misiones: se ven sus pendientes y se puede enfocar una.
    final focus = home().read<FocusMode>();
    vm.selectTab(2);
    showMissionsSheet(home());
    await _settle(tester);
    expect(find.text('Mejorar Pendientes'), findsOneWidget);
    await tester.tap(find.text('Enfocarme'));
    await _settle(tester);
    expect(find.byType(MissionsSheet), findsNothing);
    expect(focus.now?.task.id, 1);
    expect(find.text('Mejorar Pendientes'), findsOneWidget);
    await tester.tap(find.byTooltip('Pasar a otra tarea'));
    await _settle(tester);
    expect(focus.now?.task.id, 7);
    // Se puede ocultar y volver a ver.
    await tester.tap(find.byTooltip('Ocultar'));
    await _settle(tester);
    expect(
      find.descendant(
        of: find.byType(FocusBar),
        matching: find.text('comprar  leche'),
      ),
      findsNothing,
    );
    await _shot(tester, 'focus_hidden');
    await tester.tap(find.bySemanticsLabel(RegExp('^Mostrar')));
    await _settle(tester);
    expect(focus.hidden, isFalse);
    expect(find.text('comprar  leche'), findsOneWidget);
    // Sobrevive a cerrar la app.
    final saved = await SharedPreferences.getInstance();
    final reopened = FocusMode(saved, vm, missions);
    expect(reopened.now?.task.id, 7);
    reopened.dispose();
    // Al terminar una avanza a la que falta.
    await tester.tap(find.bySemanticsLabel('Marcar como hecha'));
    await _settle(tester);
    expect(focus.now?.task.id, 1);
    await vm.toggle(7);
    // Una tarea suelta: al completarla se suelta el enfoque.
    focus.startTask(4);
    await _settle(tester);
    await vm.toggle(4);
    expect(focus.now, isNull);
    await vm.toggle(4);
    expect(focus.now, isNull);
    await _settle(tester);
    // Va hasta arriba, sobre el titulo.
    expect(
      tester.getBottomLeft(find.byType(FocusBar)).dy,
      lessThan(tester.getTopLeft(find.text('Pendientes').first).dy),
    );
    await tester.tap(find.text('¿En qué te enfocas?'));
    await _settle(tester);
    await _shot(tester, 'focus_sheet');
    Finder inSheet(String text) =>
        find.descendant(of: find.byType(FocusSheet), matching: find.text(text));
    final search = find.descendant(
      of: find.byType(FocusSheet),
      matching: find.byType(TextField),
    );
    // Por texto, sin importar acentos ni mayusculas.
    await tester.enterText(search, 'CAPITULO');
    await _settle(tester);
    expect(inSheet('Leer capítulo 4'), findsOneWidget);
    expect(inSheet('Pagar internet'), findsNothing);
    expect(inSheet('Semana de exámenes'), findsNothing);
    // Por nombre de categoria.
    await tester.enterText(search, 'ejercicio');
    await _settle(tester);
    expect(inSheet('Pagar internet'), findsOneWidget);
    expect(inSheet('Comprar leche'), findsNothing);
    await tester.enterText(search, 'zzz');
    await _settle(tester);
    expect(inSheet('sin coincidencias'), findsOneWidget);
    // Tocando la categoria; el teclado abierto en pantalla chica cabe.
    await tester.enterText(search, '');
    await _settle(tester);
    await tester.tap(inSheet('Carga Tel').first);
    tester.view.physicalSize = const Size(960, 1700);
    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    await _settle(tester);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.resetViewInsets();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await _settle(tester);
    expect(
      inSheet('Ejercicio: banda local del tío Arnold en Chicago'),
      findsOneWidget,
    );
    expect(inSheet('Comprar leche'), findsNothing);
    await _shot(tester, 'focus_filter');
    await tester.tap(inSheet('Todas'));
    await _settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(FocusSheet),
        matching: find.text('Semana de exámenes'),
      ),
    );
    await _settle(tester);
    expect(focus.missionId, 1);

    for (final p in theme.available) {
      theme.select(p);
      vm.selectAll();
      settings.setAddMode(AddMode.settings);
      await _settle(tester);
      await _shot(tester, '${p.id}_home');
      settings.setAddMode(AddMode.home);
      vm.selectTab(3);
      await _settle(tester);
      expect(find.text('Añadir'), findsOneWidget);
      await _shot(tester, '${p.id}_tab');

      // Telefono muy angosto con letra grande: nada debe desbordarse.
      tester.view.physicalSize = const Size(960, 1700);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      await _settle(tester);
      openSettings(home());
      await _settle(tester);
      for (final name in [
        'General',
        'Respaldo',
        'Modo rápido',
        'Gato animado',
        'Pantalla',
        'Icono',
        'Letra',
        'Tema',
        'Categorías',
        'Tareas',
      ]) {
        await tester.ensureVisible(find.text(name));
        await _settle(tester);
        await tester.tap(find.text(name));
        await _settle(tester);
      }
      tester.view.physicalSize = const Size(1080, 2340);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      await _settle(tester);
      await _shot(tester, '${p.id}_settings');
      if (p.id == 'nyan') {
        for (final name in ['Categorías', 'Letra', 'Icono']) {
          await tester.ensureVisible(find.text(name));
          await _settle(tester);
          await tester.tap(find.text(name));
          await _settle(tester);
          if (name == 'Icono') {
            await tester.runAsync(() async {
              for (final i in AppIcon.values) {
                await precacheImage(
                  AssetImage(i.preview),
                  tester.element(find.byType(SettingsPage)),
                );
              }
            });
            await tester.ensureVisible(find.text('Compu'));
            await tester.tap(find.text('Compu'));
            await _settle(tester);
            expect(icon, 'computer');
            expect(settings.icon, AppIcon.computer);
          }
          await _shot(tester, 'nyan_$name');
        }
      }
      Navigator.of(tester.element(find.byType(SettingsPage))).pop();
      await _settle(tester);

      showMissionsSheet(home());
      await _settle(tester);
      await _shot(tester, '${p.id}_missions');
      Navigator.of(tester.element(find.byType(MissionsSheet))).pop();
      await _settle(tester);
    }

    focus.stop();

    // Cada letra cabe en pantalla chica con texto grande.
    tester.view.physicalSize = const Size(960, 1700);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    for (final f in ['', for (final f in AppFont.all) f.id]) {
      theme.selectFont(f);
      await _settle(tester);
      if (f.isNotEmpty) await _shot(tester, 'font_$f');
    }
    tester.view.physicalSize = const Size(1080, 2340);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    theme.selectFont('jetbrains');

    // Cada categoria con su letra.
    for (final (i, tab) in vm.tabs.indexed) {
      await vm.setTabFont(tab.id, AppFont.all[i].id);
    }
    theme.select(theme.available.firstWhere((p) => p.id == 'black'));
    vm.selectAll();
    // El gato recorre todos los lugares y vuelve al primero.
    for (final place in CatPlace.values) {
      expect(settings.place, place);
      await _settle(tester);
      await _shot(tester, 'place_${place.name}');
      settings.travel();
    }

    // Completar una mision lo manda a otro lugar.
    for (final id in [1, 7]) {
      await vm.toggle(id);
    }
    await _settle(tester);
    expect(settings.place, CatPlace.space);
    await _shot(tester, 'celebration');
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    for (final id in [1, 7]) {
      await vm.toggle(id);
    }

    // Ajustes de pantalla.
    settings.setPick(Pick.sort, 1);
    expect(vm.visibleTasks.last.done, isTrue);
    settings.setPick(Pick.sort, 3);
    expect(vm.visibleTasks.first.id, 7);
    settings.setFlag(Flag.hideDone, true);
    expect(vm.visibleTasks.any((t) => t.done), isFalse);
    settings.setPick(Pick.catPlace, 3);
    expect(settings.place, CatPlace.desert);
    for (final f in Flag.home) {
      settings.setFlag(f, false);
    }
    settings.setPick(Pick.textSize, 130);
    settings.setPick(Pick.categoryColumns, 1);
    await _settle(tester);
    expect(find.text('Misiones'), findsNothing);
    settings.setFlag(Flag.categories, true);
    await _settle(tester);
    await _shot(tester, 'opt_minimal');
    settings.resetOptions();
    // Titulo propio, espacio, fondo liso y preguntar antes de borrar.
    settings.setTitle('  Mi lista ');
    settings.setPick(Pick.density, 0);
    settings.setFlag(Flag.decor, false);
    settings.setFlag(Flag.confirmDelete, true);
    settings.setFlag(Flag.tags, false);
    for (final f in Flag.home) {
      settings.setFlag(f, false);
    }
    vm.selectAll();
    await _settle(tester);
    expect(find.text('Mi lista'), findsOneWidget);
    for (final style in ['win95', 'nes']) {
      theme.select(theme.available.firstWhere((p) => p.id == style));
      await _settle(tester);
      final before = vm.tasks.length;
      if (style == 'nes') {
        await tester.tap(find.byIcon(Icons.close).first);
      } else {
        await tester.drag(find.text('Comprar leche'), const Offset(-400, 0));
      }
      await _settle(tester);
      expect(find.text('¿Borrar esta tarea?'), findsOneWidget);
      await _shot(tester, 'confirm_$style');
      await tester.tap(find.text('Conservar'));
      await _settle(tester);
      expect(vm.tasks, hasLength(before));
      expect(find.text('Comprar leche'), findsOneWidget);
    }
    theme.select(theme.available.firstWhere((p) => p.id == 'black'));
    // Restablecer lo deja como venia.
    settings.resetOptions();
    await _settle(tester);
    expect(find.text('Misiones'), findsOneWidget);
    expect(settings.pick(Pick.textSize), 100);
    expect(settings.title, isEmpty);
    openSettings(home());
    await _settle(tester);
    for (final (name, shot) in [
      ('Pantalla', 'display'),
      ('Gato animado', 'cat'),
      ('Modo rápido', 'quick'),
      ('General', 'general'),
    ]) {
      await tester.ensureVisible(find.text(name).first);
      await _settle(tester);
      await tester.tap(find.text(name).first);
      await _settle(tester);
      await _shot(tester, 'opt_$shot');
    }
    Navigator.of(tester.element(find.byType(SettingsPage))).pop();
    await _settle(tester);

    // Modo rapido con otros ajustes: maximo 3, meta 100 %, una a la vez.
    final quick = home().read<QuickMode>();
    final normal = vm.tasks;
    settings.setPick(Pick.quickMax, 3);
    settings.setPick(Pick.quickGoal, 100);
    settings.setPick(Pick.quickColor, 2);
    settings.setPick(Pick.quickClock, 25);
    settings.setFlag(Flag.quickOne, true);
    for (final s in ['Uno', 'Dos', ' uno ', 'Tres', 'Cuatro']) {
      quick.add(s);
    }
    expect(quick.tasks.map((t) => t.text), ['Uno', 'Dos', 'Tres']);
    quick.start();
    await _settle(tester);
    await _settle(tester);
    await _shot(tester, 'opt_quick_custom');
    quick.toggle(1);
    quick.toggle(2);
    expect(quick.leave(), isFalse);
    quick.toggle(3);
    expect(quick.leave(), isTrue);
    expect(quick.tasks, isEmpty);
    settings.resetOptions();
    await _settle(tester);
    await _settle(tester);

    // Se escriben antes de empezar; no salen las normales, y funciona
    // aunque el modo normal este bloqueado.
    settings.setAddMode(AddMode.locked);
    tester.view.physicalSize = const Size(960, 1700);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    openQuickSetup(home());
    await _settle(tester);
    for (final task in normal) {
      expect(find.text(task.text), findsNothing);
    }
    // Sin escribir nada no se puede empezar.
    await tester.tap(find.text('Empezar'), warnIfMissed: false);
    await _settle(tester);
    expect(quick.active, isFalse);
    for (final s in ['Barrer', 'Trapear', 'Lavar trastes', 'Sacar basura']) {
      await tester.enterText(find.byType(TextField), s);
      await tester.tap(find.text('Añadir'));
      await _settle(tester);
    }
    tester.view.physicalSize = const Size(1080, 2340);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    settings.setPick(Pick.quickMax, 3);
    await _settle(tester);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byTooltip('Quitar tarea').last);
    settings.setPick(Pick.quickMax, 0);
    await _settle(tester);
    expect(quick.tasks, hasLength(3));
    for (final s in ['Tender cama', 'Regar', 'Cocinar']) {
      quick.add(s);
    }
    await _settle(tester);
    expect(find.text('Termina 4 de 6 para poder salir'), findsOneWidget);
    await _shot(tester, 'quick_setup');
    // Lo preparado sigue ahi al volver a abrir la app.
    final prefs = await SharedPreferences.getInstance();
    var again = QuickMode(prefs, SfxPlayer(), settings);
    expect((again.active, again.tasks.length), (false, 6));
    await tester.tap(find.text('Empezar'));
    await _settle(tester);
    await _settle(tester);
    expect(find.byType(TasksPage), findsNothing);
    await _shot(tester, 'quick_black');
    final sounds = audio.where((c) => c.method == 'setSourceBytes').length;
    for (final id in [1, 2, 3]) {
      quick.toggle(id);
    }
    again = QuickMode(prefs, SfxPlayer(), settings);
    expect((again.active, again.progress.done), (true, 3));
    await _settle(tester);
    await tester.tap(find.text('Volver a la normalidad'));
    await _settle(tester);
    expect(quick.leave(), isFalse);
    expect(find.byType(QuickPage), findsOneWidget);

    // RGB: el color cambia solo; apagado se queda quieto.
    Color bar() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .color!;
    final still = bar();
    await _settle(tester);
    expect(bar(), still);
    settings.setFlag(Flag.quickRgb, true);
    await _settle(tester);
    final first = bar();
    await _shot(tester, 'quick_rgb');
    await tester.pump(const Duration(seconds: 3));
    expect(bar(), isNot(first));
    await _shot(tester, 'quick_rgb2');
    quick.setLight(true);
    tester.view.physicalSize = const Size(960, 1700);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    await _settle(tester);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await _settle(tester);
    await _shot(tester, 'quick_rgb_white');
    settings.setFlag(Flag.quickRgb, false);
    await _settle(tester);
    expect(bar(), QuickColors(0, light: true).red);
    await tester.tap(find.text(quick.tasks[3].text));
    await _settle(tester);
    await _shot(tester, 'quick_free');
    expect(audio.where((c) => c.method == 'setSourceBytes').length, sounds);
    await tester.tap(find.text('Volver a la normalidad'));
    await _settle(tester);
    await _settle(tester);
    expect(find.byType(QuickPage), findsNothing);
    expect(find.byType(TasksPage), findsOneWidget);
    // Las normales quedaron exactamente igual.
    expect(vm.tasks, normal);
    settings.setAddMode(AddMode.home);
    await _settle(tester);

    showCategoryColorSheet(home(), vm.tabs[1]);
    await _settle(tester);
    await _shot(tester, 'color_wii');
    Navigator.of(home()).pop();
    await _settle(tester);

    // Muchas categorias: la pantalla muestra 6 y el resto va en una hoja.
    final before = vm.tabs.length;
    for (var i = 1; i <= 34; i++) {
      await vm.createTab('Materia numero $i');
    }
    vm.selectAll();
    theme.select(theme.available.firstWhere((p) => p.id == 'black'));
    await _settle(tester);
    expect(find.text('Materia numero 30'), findsNothing);
    await _shot(tester, 'many_home');
    final seeAll = find.text('Ver las ${before + 34} categorías');
    await tester.ensureVisible(seeAll);
    await _settle(tester);
    await tester.tap(seeAll);
    await _settle(tester);
    await _shot(tester, 'many_sheet');
    await tester.enterText(find.byType(TextField).last, 'numero 30');
    await _settle(tester);
    await tester.tap(find.text('Materia numero 30'));
    await _settle(tester);
    expect(vm.activeTab?.name, 'Materia numero 30');
    // La elegida queda a la vista aunque no estuviera entre las primeras.
    expect(find.text('Materia numero 30'), findsOneWidget);
    await _shot(tester, 'many_active');
    openSettings(home());
    await _settle(tester);
    await tester.tap(find.text('Tareas'));
    await _settle(tester);
    await _shot(tester, 'many_settings');
    Navigator.of(tester.element(find.byType(SettingsPage))).pop();
    await _settle(tester);

    showCategoryColorSheet(home(), vm.tabs.first);
    await _settle(tester);
    await _shot(tester, 'color');

    // Unir repetidas no le quita tareas a la mision.
    expect(vm.duplicates, {7: 4});
    await missions.mergeDuplicateTasks();
    expect(missions.missions.single.mission.taskIds, {1, 3, 4});

    // Las misiones se importan solas, crean lo que falta y no se repiten.
    const text =
        '>> Viaje\n> playa\n[ ] {Casa} Hacer maleta\n[ ] {} Mejorar pendientes';
    var r = await missions.import(text, missionsOnly: true);
    expect((r.added, r.missions), (1, 1));
    r = await missions.import(text, missionsOnly: true);
    expect((r.added, r.missions), (0, 0));

    // Bloqueado: ni escribiendo ni importando.
    settings.setAddMode(AddMode.locked);
    final n = vm.tasks.length;
    expect(await vm.add('otra'), AddOutcome.ignored);
    r = await missions.import('[ ] nueva');
    expect(r.added, 0);
    expect(vm.tasks, hasLength(n));
    await _settle(tester);
    await tester.pump(const Duration(minutes: 1));
  });
}
