import 'package:fetch_json_pages/fetch_json_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RenderingPage', () {
    testWidgets('renders a page from JSON', (tester) async {
      const json = '{"type": "text", "args": {"text": "Hello"}}';
      await tester.pumpWidget(
        const MaterialApp(home: RenderingPage(jsonString: json)),
      );
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('shows the error builder for invalid JSON', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RenderingPage(
            jsonString: 'not json',
            errorBuilder: (context, error) => const Text('Bad JSON'),
          ),
        ),
      );
      expect(find.text('Bad JSON'), findsOneWidget);
    });
  });

  group('JsonPages', () {
    tearDown(JsonPages.clear);

    testWidgets('renders a screen by name', (tester) async {
      JsonPages.loadFromJson('''
        {"screens": {
          "home": {"type": "text", "args": {"text": "Home screen"}},
          "login": {"type": "text", "args": {"text": "Login screen"}}
        }}
      ''');
      expect(JsonPages.screenNames, containsAll(<String>['home', 'login']));

      await tester.pumpWidget(
        const MaterialApp(home: JsonScreen(name: 'login')),
      );
      expect(find.text('Login screen'), findsOneWidget);
    });

    test('accepts a list of named screens', () {
      JsonPages.loadFromJson(
        '[{"name": "home", "screen": {"type": "text", "args": {"text": "Hi"}}}]',
      );
      expect(JsonPages.has('home'), isTrue);
    });

    testWidgets('shows the error builder for an unknown screen',
        (tester) async {
      JsonPages.loadFromJson(
        '{"home": {"type": "text", "args": {"text": "Hi"}}}',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: JsonScreen(
            name: 'missing',
            errorBuilder: (context, error) => const Text('Not found'),
          ),
        ),
      );
      expect(find.text('Not found'), findsOneWidget);
    });
  });
}
