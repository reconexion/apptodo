import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum AppLocale { es, en }

extension AppLocaleContext on BuildContext {
  AppStrings get t =>
      Localizations.of<AppStrings>(this, AppStrings) ??
      AppStrings(AppLocale.es);
}

/// Textos de la app. Nada de intl: es un mapa simple por si mas adelante
/// se quiere migrar a arb, pero para dos idiomas esto basta y sobra.
class AppStrings {
  const AppStrings(this.locale);

  final AppLocale locale;

  static const _es = <String, String>{
    'brand': 'Pendientes',
    'display_ready': 'todo listo',
    'display_one_pending': 'cosa por hacer',
    'display_many_pending': 'cosas por hacer',
    'add_placeholder': 'nueva tarea...',
    'add_button': 'Añadir',
    'search_placeholder': 'buscar...',
    'no_tabs_title': 'sin categorías',
    'no_tabs_subtitle': 'crea una desde configuración',
    'all_tab': 'Todas',
    'log_of_label': '{visible} DE {total}',
    'empty_tab_title': 'categoría vacía',
    'empty_search_title': 'sin coincidencias',
    'empty_search_subtitle': 'prueba con otra palabra',
    'settings_new_tab_placeholder': 'nueva categoría',
    'settings_hold_delete': 'MANTÉN P/ BORRAR',
    'settings_hold_confirm': 'TOCA PARA CONFIRMAR',
    'settings_hold_import': 'MANTÉN P/ IMPORTAR',
    'msg_tab_created': 'categoría "{name}" creada',
    'msg_tab_renamed': 'renombrada a "{name}"',
    'msg_tab_deleted': 'categoría "{name}" eliminada',
    'msg_tab_name_needed': 'escribe un nombre para la categoría',
    'msg_copied': 'respaldo copiado al portapapeles',
    'msg_clipboard_empty': 'el portapapeles está vacío',
    'msg_pasted': 'texto pegado, mantén presionado para importar',
    'msg_backup_needed': 'pega primero un respaldo',
    'task_tabs_title': 'categorías ligadas',
    'missions_entry': 'Misiones',
    'missions_entry_none': 'agrupa tareas y complétalas todas',
    'missions_entry_summary': '{active} activas · {done} completadas',
    'missions_new': 'Nueva misión',
    'missions_empty_title': 'sin misiones',
    'missions_empty_subtitle':
        'una misión agrupa varias tareas: cuando las completas todas, '
        'se cumple la misión.',
    'mission_progress': '{done} / {total} tareas',
    'mission_done_badge': 'COMPLETADA',
    'mission_editor_new': 'NUEVA MISIÓN',
    'mission_editor_edit': 'EDITAR MISIÓN',
    'mission_title_label': 'TÍTULO',
    'mission_title_placeholder': 'ej. semana de exámenes',
    'mission_desc_label': 'LO QUE SE HARÁ',
    'mission_desc_placeholder': 'describe el objetivo de la misión...',
    'mission_tasks_label': 'TAREAS DE LA MISIÓN',
    'mission_tasks_count': '{count} elegidas',
    'mission_tasks_search': 'buscar tarea...',
    'mission_no_tasks': 'todavía no tienes tareas: crea algunas primero.',
    'mission_save': 'GUARDAR',
    'mission_hold_delete': 'MANTÉN P/ BORRAR',
    'msg_mission_needs_title': 'ponle un título a la misión',
    'msg_mission_needs_tasks': 'elige al menos una tarea',
    'mission_complete_title': '¡MISIÓN COMPLETADA!',
    'mission_complete_tasks': '{count} tareas cumplidas',
    'mission_complete_tap': 'toca para continuar',
    'settings_title': 'Configuración',
    'settings_general': 'General',
    'settings_language': 'Idioma',
    'settings_sound': 'Sonidos',
    'settings_on': 'Sí',
    'settings_off': 'No',
    'settings_theme': 'Tema',
    'settings_tasks': 'Tareas',
    'settings_tabs': 'Categorías',
    'settings_backup': 'Respaldo',
    'settings_tabs_hint':
        'Toca el círculo para cambiar color y letra, y el nombre para editarlo. Borrar una categoría no borra sus tareas.',
    'settings_tab_create': 'Crear categoría',
    'settings_add_mode': 'Agregar tareas desde',
    'add_mode_home': 'Inicio',
    'add_mode_settings': 'Aquí',
    'add_mode_locked': 'Bloqueado',
    'add_mode_home_hint':
        'El campo para escribir tareas aparece al abrir una categoría.',
    'add_mode_settings_hint':
        'El inicio queda limpio y las tareas se agregan solo desde esta sección.',
    'add_mode_locked_hint':
        'No se pueden crear tareas nuevas, ni escribiendo ni importando.',
    'settings_merge': 'Unir tareas repetidas ({count})',
    'settings_export_hint':
        'Copia tus tareas, categorías y misiones como texto.',
    'settings_copy': 'Copiar respaldo',
    'settings_import_hint':
        'Pega un respaldo de tareas, de misiones o de ambas. Lo que ya tienes no se borra ni se repite.',
    'settings_paste': 'Pegar',
    'color_title': 'Estilo de {name}',
    'color_hue': 'Tono',
    'color_light': 'Brillo',
    'search_open': 'Buscar',
    'close': 'Cerrar',
    'msg_added': 'Tarea agregada',
    'msg_task_updated': 'Ya existía: quedó pendiente en esta categoría',
    'msg_task_duplicate': 'Esa tarea ya existe',
    'msg_merged': '{count} repetidas unidas',
    'msg_import_done':
        '{added} tareas nuevas, {existing} ya existían, {missions} misiones',
    'msg_import_locked':
        'Modo bloqueado: {missions} misiones importadas, ninguna tarea nueva',
    'msg_import_invalid': 'El texto no tiene tareas ni misiones válidas',
    'msg_no_missions_text': 'El portapapeles no tiene misiones',
    'missions_export': 'Copiar',
    'missions_import': 'Importar',
    'msg_missions_copied': 'Misiones copiadas al portapapeles',
    'msg_missions_imported':
        '{missions} misiones importadas, {added} tareas nuevas',
    'no_tabs_open_settings': 'Abrir configuración',
    'stat_missions': 'misiones',
    'stat_categories': 'categorías',
    'stat_done': 'hechas',
    'categories_all': 'Ver las {count} categorías',
    'settings_font': 'Letra',
    'settings_font_hint':
        'Cada categoría puede tener la suya en Categorías, tocando su círculo.',
    'font_app': 'La misma de la app',
    'font_theme': 'La de cada tema',
    'settings_cat': 'Gato animado',
    'settings_icon': 'Icono',
    'settings_icon_hint':
        'El icono cambia al salir de la app. Puede tardar unos segundos, y quizá tengas que volver a ponerlo en tu pantalla de inicio.',
    'icon_cat': 'Gato',
    'icon_computer': 'Compu',
    'icon_amber': 'Ámbar',
    'icon_green': 'Verde',
    'icon_blue': 'Azul',
    'icon_white': 'Blanco',
    'icon_nyan': 'Nyan',
    'icon_anime': 'Anime',
    'icon_simple': 'Simple',
  };

  static const _en = <String, String>{
    'brand': 'Tasks',
    'display_ready': 'all done',
    'display_one_pending': 'task left',
    'display_many_pending': 'tasks left',
    'add_placeholder': 'new task...',
    'add_button': 'Add',
    'search_placeholder': 'search...',
    'no_tabs_title': 'no categories',
    'no_tabs_subtitle': 'create one from settings',
    'all_tab': 'All',
    'log_of_label': '{visible} OF {total}',
    'empty_tab_title': 'empty category',
    'empty_search_title': 'no matches',
    'empty_search_subtitle': 'try a different word',
    'settings_new_tab_placeholder': 'new category',
    'settings_hold_delete': 'HOLD TO DELETE',
    'settings_hold_confirm': 'TAP TO CONFIRM',
    'settings_hold_import': 'HOLD TO IMPORT',
    'msg_tab_created': '"{name}" category created',
    'msg_tab_renamed': 'renamed to "{name}"',
    'msg_tab_deleted': '"{name}" category deleted',
    'msg_tab_name_needed': 'type a name for the category',
    'msg_copied': 'backup copied to clipboard',
    'msg_clipboard_empty': 'clipboard is empty',
    'msg_pasted': 'text pasted, hold to import',
    'msg_backup_needed': 'paste a backup first',
    'task_tabs_title': 'linked categories',
    'missions_entry': 'Missions',
    'missions_entry_none': 'group tasks and finish them all',
    'missions_entry_summary': '{active} active · {done} complete',
    'missions_new': 'New mission',
    'missions_empty_title': 'no missions',
    'missions_empty_subtitle':
        'a mission groups several tasks: finish them all and the '
        'mission is complete.',
    'mission_progress': '{done} / {total} tasks',
    'mission_done_badge': 'COMPLETE',
    'mission_editor_new': 'NEW MISSION',
    'mission_editor_edit': 'EDIT MISSION',
    'mission_title_label': 'TITLE',
    'mission_title_placeholder': 'e.g. exam week',
    'mission_desc_label': 'WHAT WILL BE DONE',
    'mission_desc_placeholder': 'describe the goal of the mission...',
    'mission_tasks_label': 'MISSION TASKS',
    'mission_tasks_count': '{count} selected',
    'mission_tasks_search': 'search task...',
    'mission_no_tasks': 'you have no tasks yet: create some first.',
    'mission_save': 'SAVE',
    'mission_hold_delete': 'HOLD TO DELETE',
    'msg_mission_needs_title': 'give the mission a title',
    'msg_mission_needs_tasks': 'pick at least one task',
    'mission_complete_title': 'MISSION COMPLETE!',
    'mission_complete_tasks': '{count} tasks done',
    'mission_complete_tap': 'tap to continue',
    'settings_title': 'Settings',
    'settings_general': 'General',
    'settings_language': 'Language',
    'settings_sound': 'Sounds',
    'settings_on': 'On',
    'settings_off': 'Off',
    'settings_theme': 'Theme',
    'settings_tasks': 'Tasks',
    'settings_tabs': 'Categories',
    'settings_backup': 'Backup',
    'settings_tabs_hint':
        'Tap the circle to change color and font, and the name to edit it. Deleting a category keeps its tasks.',
    'settings_tab_create': 'Create category',
    'settings_add_mode': 'Add tasks from',
    'add_mode_home': 'Home',
    'add_mode_settings': 'Here',
    'add_mode_locked': 'Locked',
    'add_mode_home_hint':
        'The new task field shows up when you open a category.',
    'add_mode_settings_hint':
        'Home stays clean and tasks are added only from this section.',
    'add_mode_locked_hint':
        'No new tasks can be created, by typing or importing.',
    'settings_merge': 'Merge repeated tasks ({count})',
    'settings_export_hint':
        'Copies your tasks, categories and missions as text.',
    'settings_copy': 'Copy backup',
    'settings_import_hint':
        'Paste a backup of tasks, missions or both. Nothing you have is deleted or repeated.',
    'settings_paste': 'Paste',
    'color_title': '{name} style',
    'color_hue': 'Hue',
    'color_light': 'Brightness',
    'search_open': 'Search',
    'close': 'Close',
    'msg_added': 'Task added',
    'msg_task_updated': 'Already existed: now pending in this category',
    'msg_task_duplicate': 'That task already exists',
    'msg_merged': '{count} repeated tasks merged',
    'msg_import_done':
        '{added} new tasks, {existing} already existed, {missions} missions',
    'msg_import_locked': 'Locked: {missions} missions imported, no new tasks',
    'msg_import_invalid': 'The text has no valid tasks or missions',
    'msg_no_missions_text': 'The clipboard has no missions',
    'missions_export': 'Copy',
    'missions_import': 'Import',
    'msg_missions_copied': 'Missions copied to clipboard',
    'msg_missions_imported': '{missions} missions imported, {added} new tasks',
    'no_tabs_open_settings': 'Open settings',
    'stat_missions': 'missions',
    'stat_categories': 'categories',
    'stat_done': 'done',
    'categories_all': 'See all {count} categories',
    'settings_font': 'Font',
    'settings_font_hint':
        'Each category can have its own in Categories, by tapping its circle.',
    'font_app': 'Same as the app',
    'font_theme': 'Each theme’s own',
    'settings_cat': 'Animated cat',
    'settings_icon': 'Icon',
    'settings_icon_hint':
        'The icon changes when you leave the app. It can take a few seconds, and you may need to add it to your home screen again.',
    'icon_cat': 'Cat',
    'icon_computer': 'Computer',
    'icon_amber': 'Amber',
    'icon_green': 'Green',
    'icon_blue': 'Blue',
    'icon_white': 'White',
    'icon_nyan': 'Nyan',
    'icon_anime': 'Anime',
    'icon_simple': 'Simple',
  };

  Map<String, String> get _table => locale == AppLocale.es ? _es : _en;

  String t(String key, [Map<String, Object>? args]) {
    var text = _table[key] ?? key;
    args?.forEach((k, v) {
      text = text.replaceAll('{$k}', '$v');
    });
    return text;
  }
}

/// Delegate minimo para que Localizations.of funcione.
class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate(this.locale);

  final AppLocale locale;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture(AppStrings(this.locale));

  @override
  bool shouldReload(covariant AppStringsDelegate old) => old.locale != locale;
}
