import 'package:fetch_json_pages/fetch_json_pages.dart';
import 'package:flutter/material.dart';

// In a real app your server returns this JSON. Here it is inline so the
// example runs without a server.
const _allScreens = r'''
{
  "home": {
    "type": "scaffold",
    "args": {
      "appBar": {"type": "app_bar", "args": {"title": {"type": "text", "args": {"text": "Home"}}}},
      "body": {
        "type": "center",
        "args": {
          "child": {
            "type": "elevated_button",
            "args": {
              "onPressed": "${open_screen('details')}",
              "child": {"type": "text", "args": {"text": "Open details"}}
            }
          }
        }
      }
    }
  },
  "details": {
    "type": "scaffold",
    "args": {
      "appBar": {"type": "app_bar", "args": {"title": {"type": "text", "args": {"text": "Details"}}}},
      "body": {
        "type": "center",
        "args": {
          "child": {
            "type": "elevated_button",
            "args": {
              "onPressed": "${close_screen()}",
              "child": {"type": "text", "args": {"text": "Go back"}}
            }
          }
        }
      }
    }
  }
}
''';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // In a real app, load a folder of screen files instead:
  //   await JsonPages.initializeFromAssetFolder('assets/json/');
  // or the same folder on your server:
  //   await JsonPages.initializeFromFolder(
  //     baseUrl: 'https://example.com/screens/',
  //     fallbackAssetFolder: 'assets/json/',
  //   );
  JsonPages.loadFromJson(_allScreens);

  runApp(const ExampleApp());
}

/// A minimal app whose screens all come from JSON.
class ExampleApp extends StatelessWidget {
  /// Creates the example app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: JsonPages.navigatorKey,
      home: const JsonScreen(name: 'home'),
    );
  }
}
