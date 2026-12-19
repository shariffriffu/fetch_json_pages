import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:json_dynamic_widget/json_dynamic_widget.dart'
    show JsonWidgetData, JsonWidgetRegistry;

/// Builds the widget shown when the JSON cannot be parsed or rendered.
typedef RenderingErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
);

/// A widget that renders a single page from a JSON string you already have using
/// [json_dynamic_widget](https://pub.dev/packages/json_dynamic_widget).
///
/// To download all screens from a server and open them by name, use
/// `JsonPages` and `JsonScreen` instead.
///
/// Push it like any other page:
///
/// ```dart
/// final screen = await rootBundle.loadString('assets/json/screen.json');
/// Navigator.of(context).push(
///   MaterialPageRoute(builder: (_) => RenderingPage(jsonString: screen)),
/// );
/// ```
class RenderingPage extends StatefulWidget {
  /// Creates a page that renders [jsonString].
  ///
  /// The JSON must follow the json_dynamic_widget format, for example
  /// `{"type": "scaffold", "args": {...}}`.
  const RenderingPage({
    super.key,
    required this.jsonString,
    this.registry,
    this.errorBuilder,
  });

  /// The JSON description of the page to render.
  final String jsonString;

  /// The registry used to build the widgets.
  ///
  /// Defaults to [JsonWidgetRegistry.instance]. Pass your own registry to use
  /// custom widgets, functions or variables.
  final JsonWidgetRegistry? registry;

  /// Builds the widget shown when [jsonString] is invalid.
  ///
  /// Defaults to Flutter's [ErrorWidget].
  final RenderingErrorBuilder? errorBuilder;

  @override
  State<RenderingPage> createState() => _RenderingPageState();
}

class _RenderingPageState extends State<RenderingPage> {
  JsonWidgetData? _data;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(covariant RenderingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jsonString != widget.jsonString ||
        oldWidget.registry != widget.registry) {
      _parse();
    }
  }

  void _parse() {
    try {
      final dynamic decoded = json.decode(widget.jsonString);
      _data = JsonWidgetData.fromDynamic(
        decoded,
        registry: widget.registry ?? JsonWidgetRegistry.instance,
      );
      _error = null;
    } catch (e) {
      _data = null;
      _error = e;
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final data = _data;
    if (error != null || data == null) {
      final shown = error ?? StateError('No widget data');
      return widget.errorBuilder?.call(context, shown) ?? ErrorWidget(shown);
    }
    return data.build(context: context);
  }
}
