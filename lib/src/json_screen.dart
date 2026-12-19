import 'package:flutter/material.dart';
import 'package:json_dynamic_widget/json_dynamic_widget.dart'
    show JsonWidgetData;

import 'fetch_json_pages.dart' show RenderingErrorBuilder;
import 'json_pages.dart';

/// Shows the screen called [name] from the screens loaded by [JsonPages].
///
/// While the screens are downloading it shows [loadingBuilder] (a spinner by
/// default). When the screen arrives it is rendered, and it updates
/// automatically after [JsonPages.refresh].
class JsonScreen extends StatelessWidget {
  /// Creates a widget that renders the screen called [name].
  const JsonScreen({
    super.key,
    required this.name,
    this.loadingBuilder,
    this.errorBuilder,
  });

  /// The name of the screen, as sent by your server.
  final String name;

  /// Builds the widget shown while screens are loading.
  final WidgetBuilder? loadingBuilder;

  /// Builds the widget shown when the screen can't be loaded or rendered.
  final RenderingErrorBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: JsonPages.changes,
      builder: (context, _) {
        final data = JsonPages.screen(name);
        if (data != null) {
          try {
            return JsonWidgetData.fromDynamic(
              data,
              registry: JsonPages.registry,
            ).build(context: context);
          } catch (e) {
            return _error(context, e);
          }
        }
        if (JsonPages.isLoading) {
          return loadingBuilder?.call(context) ??
              const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return _error(
          context,
          JsonPages.error ?? StateError('Screen "$name" was not found.'),
        );
      },
    );
  }

  Widget _error(BuildContext context, Object error) =>
      errorBuilder?.call(context, error) ??
      Scaffold(body: Center(child: ErrorWidget(error)));
}
