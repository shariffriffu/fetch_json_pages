import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:json_dynamic_widget/json_dynamic_widget.dart'
    show JsonWidgetRegistry;

import 'json_screen.dart';

/// Loads all your screens once, keeps them in memory, and opens them by name.
///
/// Screens can come from a folder of JSON files in your app's assets
/// ([initializeFromAssetFolder]), a folder of JSON files on your server
/// ([initializeFromFolder]), or one JSON file holding every screen
/// ([initialize]). In a folder, each file is one screen named after the file:
/// `login.json` becomes the screen `login`.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await JsonPages.initializeFromAssetFolder('assets/json/');
///   runApp(MaterialApp(
///     navigatorKey: JsonPages.navigatorKey,
///     home: const JsonScreen(name: 'home'),
///   ));
/// }
/// ```
///
/// A single file given to [initialize] can have any of these shapes:
///
/// * `{"home": {...}, "login": {...}}`
/// * `{"screens": {"home": {...}, "login": {...}}}`
/// * `[{"name": "home", "screen": {...}}, ...]`
///
/// Inside a screen, buttons can open other screens with
/// `"onPressed": "${open_screen('login')}"` and go back with
/// `"onPressed": "${close_screen()}"`.
class JsonPages {
  JsonPages._();

  /// Navigator key used by [open] when no `context` is passed and by the
  /// `open_screen` / `close_screen` JSON functions.
  ///
  /// Give it to `MaterialApp(navigatorKey: JsonPages.navigatorKey)`.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final ValueNotifier<int> _revision = ValueNotifier<int>(0);
  static Map<String, dynamic> _screens = <String, dynamic>{};
  static bool _isLoading = false;
  static Object? _error;
  static Future<Map<String, dynamic>> Function()? _loader;
  static Future<Map<String, dynamic>> Function()? _fallback;
  static JsonWidgetRegistry _registry = JsonWidgetRegistry.instance;
  static bool _functionsRegistered = false;

  /// Notifies listeners whenever screens are loaded, refreshed or fail.
  static Listenable get changes => _revision;

  /// Whether screens are being downloaded right now.
  static bool get isLoading => _isLoading;

  /// The error from the last load, if it failed and no fallback was used.
  static Object? get error => _error;

  /// The names of all loaded screens.
  static Iterable<String> get screenNames => _screens.keys;

  /// The registry used to build the screens.
  static JsonWidgetRegistry get registry => _registry;

  /// Whether a screen called [name] has been loaded.
  static bool has(String name) => _screens.containsKey(name);

  /// The raw JSON of the screen called [name], or `null` if it is unknown.
  static dynamic screen(String name) => _screens[name];

  /// Downloads all screens from one JSON file at [url].
  ///
  /// [headers] are sent with the request, for example an auth token.
  /// If the download fails, screens are loaded from [fallbackAsset] (one
  /// file) or [fallbackAssetFolder] (a folder of files) instead, so the app
  /// still works offline. Pass [registry] to use custom widgets or functions.
  static Future<void> initialize({
    required String url,
    Map<String, String>? headers,
    String? fallbackAsset,
    String? fallbackAssetFolder,
    JsonWidgetRegistry? registry,
  }) {
    _setRegistry(registry);
    _loader = () async => _parseScreens(await _get(url, headers));
    _fallback = _fallbackLoader(fallbackAsset, fallbackAssetFolder);
    return refresh();
  }

  /// Downloads a folder of screen files from your server.
  ///
  /// Each screen is fetched from `<baseUrl>/<name>.json`. List the names in
  /// [screens]; if you leave it out, the names are read from
  /// `<baseUrl>/index.json`, which must be a JSON list such as
  /// `["home", "login", "profile"]`. All files are downloaded in parallel.
  ///
  /// [headers], [fallbackAsset], [fallbackAssetFolder] and [registry] work as
  /// in [initialize].
  static Future<void> initializeFromFolder({
    required String baseUrl,
    List<String>? screens,
    Map<String, String>? headers,
    String? fallbackAsset,
    String? fallbackAssetFolder,
    JsonWidgetRegistry? registry,
  }) {
    _setRegistry(registry);
    final base = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    _loader = () async {
      final names = screens ??
          (await _get('${base}index.json', headers) as List)
              .map((e) => e.toString())
              .toList();
      final files = await Future.wait(
        names.map((name) => _get('$base$name.json', headers)),
      );
      return <String, dynamic>{
        for (var i = 0; i < names.length; i++) names[i]: files[i],
      };
    };
    _fallback = _fallbackLoader(fallbackAsset, fallbackAssetFolder);
    return refresh();
  }

  /// Loads every `.json` file in an asset [folder] as a screen.
  ///
  /// List the folder under `flutter: assets:` in your app's `pubspec.yaml`,
  /// for example `- assets/json/`. Each file becomes a screen named after
  /// the file, so `assets/json/login.json` is the screen `login` and
  /// `assets/json/auth/otp.json` is `auth/otp`.
  static Future<void> initializeFromAssetFolder(
    String folder, {
    JsonWidgetRegistry? registry,
  }) {
    _setRegistry(registry);
    _loader = () => _loadAssetFolder(folder);
    _fallback = null;
    return refresh();
  }

  /// Loads all screens from one asset file bundled with the app.
  static Future<void> initializeFromAsset(
    String assetPath, {
    JsonWidgetRegistry? registry,
  }) {
    _setRegistry(registry);
    _loader = () async =>
        _parseScreens(json.decode(await rootBundle.loadString(assetPath)));
    _fallback = null;
    return refresh();
  }

  /// Loads all screens from a JSON string you already have.
  static void loadFromJson(String jsonString, {JsonWidgetRegistry? registry}) {
    if (registry != null || !_functionsRegistered) _setRegistry(registry);
    _screens = _parseScreens(json.decode(jsonString));
    _error = null;
    _notify();
  }

  /// Loads the screens again from the same place as the last `initialize`
  /// call.
  ///
  /// Screens already loaded stay on screen until the new ones arrive.
  static Future<void> refresh() async {
    final loader = _loader;
    if (loader == null) {
      throw StateError('Call one of the JsonPages.initialize methods first.');
    }
    _isLoading = true;
    _notify();
    try {
      _screens = await loader();
      _error = null;
    } catch (e) {
      final fallback = _fallback;
      if (fallback != null && _screens.isEmpty) {
        try {
          _screens = await fallback();
          _error = null;
        } catch (_) {
          _error = e;
        }
      } else {
        _error = e;
      }
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Opens the screen called [name].
  ///
  /// Uses [context]'s navigator if given, otherwise [navigatorKey].
  /// Set [replace] to replace the current screen instead of pushing.
  static Future<T?> open<T>(
    String name, {
    BuildContext? context,
    bool replace = false,
  }) {
    final navigator =
        context != null ? Navigator.of(context) : navigatorKey.currentState;
    if (navigator == null) {
      throw StateError(
        'No navigator found. Pass a context or set '
        'MaterialApp(navigatorKey: JsonPages.navigatorKey).',
      );
    }
    final route = MaterialPageRoute<T>(
      settings: RouteSettings(name: name),
      builder: (_) => JsonScreen(name: name),
    );
    return replace
        ? navigator.pushReplacement<T, Object?>(route)
        : navigator.push<T>(route);
  }

  /// Removes all loaded screens. Mainly useful in tests.
  static void clear() {
    _screens = <String, dynamic>{};
    _error = null;
    _notify();
  }

  static void _notify() => _revision.value++;

  static void _setRegistry(JsonWidgetRegistry? registry) {
    _registry = registry ?? JsonWidgetRegistry.instance;
    _registry.registerFunction(
      'open_screen',
      ({required List<dynamic>? args, required JsonWidgetRegistry registry}) =>
          () => open<void>(args![0].toString()),
    );
    _registry.registerFunction(
      'close_screen',
      ({required List<dynamic>? args, required JsonWidgetRegistry registry}) =>
          () => navigatorKey.currentState?.maybePop(),
    );
    _functionsRegistered = true;
  }

  static Future<dynamic> _get(String url, Map<String, String>? headers) async {
    final uri = Uri.parse(url);
    final response = await http.get(uri, headers: headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Server returned ${response.statusCode} for $url',
        uri,
      );
    }
    return json.decode(utf8.decode(response.bodyBytes));
  }

  static Future<Map<String, dynamic>> _loadAssetFolder(String folder) async {
    final prefix = folder.endsWith('/') ? folder : '$folder/';
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = manifest
        .listAssets()
        .where((path) => path.startsWith(prefix) && path.endsWith('.json'))
        .toList();
    if (paths.isEmpty) {
      throw StateError(
        'No .json files found in "$prefix". Add it under flutter: assets: '
        'in pubspec.yaml.',
      );
    }
    final files = await Future.wait(paths.map(rootBundle.loadString));
    return <String, dynamic>{
      for (var i = 0; i < paths.length; i++)
        paths[i].substring(prefix.length, paths[i].length - '.json'.length):
            json.decode(files[i]),
    };
  }

  static Future<Map<String, dynamic>> Function()? _fallbackLoader(
    String? asset,
    String? assetFolder,
  ) {
    if (assetFolder != null) return () => _loadAssetFolder(assetFolder);
    if (asset != null) {
      return () async =>
          _parseScreens(json.decode(await rootBundle.loadString(asset)));
    }
    return null;
  }

  static Map<String, dynamic> _parseScreens(dynamic decoded) {
    if (decoded is Map && decoded['screens'] is Map) {
      decoded = decoded['screens'];
    } else if (decoded is Map && decoded['screens'] is List) {
      decoded = decoded['screens'];
    }
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    if (decoded is List) {
      final result = <String, dynamic>{};
      for (final item in decoded) {
        if (item is Map && item['name'] != null && item['screen'] != null) {
          result[item['name'].toString()] = item['screen'];
        } else {
          throw const FormatException(
            'Each item in the list needs "name" and "screen".',
          );
        }
      }
      return result;
    }
    throw const FormatException(
      'Expected a map of screens or a list of {"name", "screen"} items.',
    );
  }
}
