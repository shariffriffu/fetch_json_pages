# fetch_json_pages

[![pub package](https://img.shields.io/pub/v/fetch_json_pages.svg)](https://pub.dev/packages/fetch_json_pages)
[![pub points](https://img.shields.io/pub/points/fetch_json_pages)](https://pub.dev/packages/fetch_json_pages/score)
[![likes](https://img.shields.io/pub/likes/fetch_json_pages)](https://pub.dev/packages/fetch_json_pages/score)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/shariffriffu/fetch_json_pages/blob/main/LICENSE)

**Server-driven UI for Flutter.** Describe each screen of your app as a JSON file, keep the files in a folder (in your app's assets or on your server), and let this package load the whole folder and render any screen by name.

Change a screen's layout, text, colours or buttons by editing a JSON file. No new build, no app store review.

Screens are rendered with [json_dynamic_widget](https://pub.dev/packages/json_dynamic_widget), so every standard Flutter widget (`Scaffold`, `Column`, `Text`, `ElevatedButton`, `TextFormField`, `Image`, and many more) is available out of the box.

---

## Contents

- [Features](#features)
- [How it works](#how-it-works)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Loading screens](#loading-screens)
- [Writing a screen in JSON](#writing-a-screen-in-json)
- [Navigating between screens](#navigating-between-screens)
- [Loading and error states](#loading-and-error-states)
- [Updating screens at runtime](#updating-screens-at-runtime)
- [Custom widgets and functions](#custom-widgets-and-functions)
- [Rendering a single JSON string](#rendering-a-single-json-string)
- [API reference](#api-reference)
- [FAQ](#faq)
- [Contributing](#contributing)

---

## Features

- 📁 **Load a whole folder of screens** in one call: one JSON file per screen, named after the file.
- 🌐 **Assets or server.** Bundle screens in the app, download them from your backend, or both.
- 📴 **Offline fallback.** If the server can't be reached, screens load from a folder bundled with the app.
- 🔐 **Auth headers** for protected endpoints.
- 🧭 **Navigation from JSON.** Buttons can open other screens with `${open_screen('login')}` and go back with `${close_screen()}`.
- 🔄 **Live refresh.** Call `JsonPages.refresh()` and every open screen redraws with the new JSON.
- ⏳ **Built-in loading and error states**, both customisable.
- 🧩 **Extensible.** Plug in your own widgets and functions through a `JsonWidgetRegistry`.
- 📱 Works on **Android, iOS, web, macOS, Windows and Linux**.

---

## How it works

```
 assets/json/  or  https://your-server.com/screens/
 ├── home.json
 ├── login.json            JsonPages.initialize...()
 └── profile.json   ───────────────────────────────▶  screens kept in memory
                                                       { home, login, profile }
                                                               │
                                  JsonScreen(name: 'login')    │
                                  JsonPages.open('login')  ◀───┘
                                  ${open_screen('login')}
                                               │
                                               ▼
                                    real Flutter widgets on screen
```

1. At startup, the package loads every screen file from the folder you point it at.
2. Each file becomes a screen named after the file: `login.json` → `login`.
3. You show a screen with `JsonScreen(name: 'login')`, or open it with `JsonPages.open('login')`.
4. json_dynamic_widget turns the JSON into real Flutter widgets.

---

## Installation

```bash
flutter pub add fetch_json_pages
```

Then import it:

```dart
import 'package:fetch_json_pages/fetch_json_pages.dart';
```

---

## Quick start

**1. Create a folder of screens** in your app:

```
assets/json/
  home.json
  login.json
```

**2. Register the folder** in your app's `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/json/
```

**3. Load the folder and show the first screen:**

```dart
import 'package:fetch_json_pages/fetch_json_pages.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JsonPages.initializeFromAssetFolder('assets/json/');

  runApp(MaterialApp(
    navigatorKey: JsonPages.navigatorKey,
    home: const JsonScreen(name: 'home'),
  ));
}
```

That's it. `home.json` is now your home screen.

---

## Loading screens

Pick the source that fits your app. Every method loads all screens at once and keeps them in memory, so opening a screen afterwards is instant.

### From a folder in your assets

```dart
await JsonPages.initializeFromAssetFolder('assets/json/');
```

Every `.json` file in the folder (including subfolders) is loaded. Subfolders become part of the name: `assets/json/auth/otp.json` → `auth/otp`.

### From a folder on your server

```dart
await JsonPages.initializeFromFolder(
  baseUrl: 'https://your-server.com/screens/',
  headers: {'Authorization': 'Bearer <token>'},   // optional
  fallbackAssetFolder: 'assets/json/',            // optional, used when offline
);
```

The package needs to know which files exist, because a web server doesn't list a folder's contents. Either:

- put an **`index.json`** in the folder listing the screen names:

  ```json
  ["home", "login", "profile"]
  ```

- or pass the names directly with `screens: ['home', 'login', 'profile']`.

The package then downloads `home.json`, `login.json` and `profile.json` **in parallel**.

### From one file holding every screen

```dart
await JsonPages.initialize(
  url: 'https://your-server.com/screens.json',
  fallbackAsset: 'assets/screens.json',   // optional
);
```

The file can be shaped in any of these ways:

```json
{ "home": { ... }, "login": { ... } }
```

```json
{ "screens": { "home": { ... }, "login": { ... } } }
```

```json
[ { "name": "home", "screen": { ... } }, { "name": "login", "screen": { ... } } ]
```

### From a single asset file or a string

```dart
await JsonPages.initializeFromAsset('assets/screens.json');
JsonPages.loadFromJson(myJsonString);
```

---

## Writing a screen in JSON

Every widget is an object with a `type` (the widget's name in `snake_case`) and `args` (its parameters).

```json
{
  "type": "scaffold",
  "args": {
    "appBar": {
      "type": "app_bar",
      "args": {
        "title": { "type": "text", "args": { "text": "Welcome" } },
        "backgroundColor": "#1569C7"
      }
    },
    "body": {
      "type": "padding",
      "args": {
        "padding": [20, 20, 20, 20],
        "child": {
          "type": "column",
          "args": {
            "crossAxisAlignment": "stretch",
            "children": [
              {
                "type": "text",
                "args": {
                  "text": "Hello from JSON 👋",
                  "style": { "fontSize": 22, "fontWeight": "bold" }
                }
              },
              { "type": "sized_box", "args": { "height": 24 } },
              {
                "type": "elevated_button",
                "args": {
                  "onPressed": "${open_screen('login')}",
                  "child": { "type": "text", "args": { "text": "Log in" } }
                }
              }
            ]
          }
        }
      }
    }
  }
}
```

The same screen in Dart would be `Scaffold(appBar: AppBar(...), body: Padding(child: Column(children: [...])))`.

For the full list of supported widgets and their arguments, see the [json_dynamic_widget documentation](https://pub.dev/packages/json_dynamic_widget).

---

## Navigating between screens

**From JSON**, using the built-in functions:

| JSON | What it does |
|---|---|
| `"onPressed": "${open_screen('profile')}"` | Opens the `profile` screen |
| `"onPressed": "${close_screen()}"` | Goes back to the previous screen |

These need `navigatorKey: JsonPages.navigatorKey` on your `MaterialApp`.

**From Dart:**

```dart
JsonPages.open('profile');                         // push
JsonPages.open('dashboard', replace: true);        // replace the current screen
JsonPages.open('settings', context: context);      // use a specific Navigator
```

You can also embed a JSON screen anywhere in a normal Flutter widget tree:

```dart
Scaffold(
  appBar: AppBar(title: const Text('Native app bar')),
  body: const JsonScreen(name: 'promo_banner'),
);
```

---

## Loading and error states

While screens are downloading, `JsonScreen` shows a spinner. If a screen is missing or its JSON is invalid, it shows an error instead of crashing. Both can be customised:

```dart
JsonScreen(
  name: 'home',
  loadingBuilder: (context) => const MySplashScreen(),
  errorBuilder: (context, error) => MyErrorScreen(
    message: 'Something went wrong',
    onRetry: JsonPages.refresh,
  ),
);
```

You can also check the state yourself:

```dart
JsonPages.isLoading;    // true while downloading
JsonPages.error;        // the last error, if loading failed
JsonPages.screenNames;  // names of all loaded screens
JsonPages.has('login'); // whether a screen exists
```

---

## Updating screens at runtime

```dart
await JsonPages.refresh();
```

This reloads the screens from the same place as your `initialize...` call. Screens that are already open redraw automatically with the new JSON. A good place for it is a pull-to-refresh, an app resume, or a push notification from your backend.

---

## Custom widgets and functions

To use your own widgets, or call your own Dart code from a button, register them on a `JsonWidgetRegistry` and pass it in:

```dart
final registry = JsonWidgetRegistry.instance;

registry.registerFunction(
  'logout',
  ({required List<dynamic>? args, required JsonWidgetRegistry registry}) =>
      () => authService.logout(),
);

await JsonPages.initializeFromAssetFolder('assets/json/', registry: registry);
```

```json
{ "type": "text_button",
  "args": {
    "onPressed": "${logout()}",
    "child": { "type": "text", "args": { "text": "Log out" } }
  } }
```

See the json_dynamic_widget docs for registering custom widget types.

---

## Rendering a single JSON string

If you already have one screen's JSON as a string, `RenderingPage` renders it directly. This is how versions 0.0.x worked, and it is still supported:

```dart
final screen = await rootBundle.loadString('assets/json/signup.json');

Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => RenderingPage(jsonString: screen)),
);
```

---

## API reference

### `JsonPages`

| Member | Description |
|---|---|
| `initializeFromAssetFolder(folder, {registry})` | Load every `.json` file in an asset folder |
| `initializeFromFolder({baseUrl, screens, headers, fallbackAsset, fallbackAssetFolder, registry})` | Download a folder of screen files from your server |
| `initialize({url, headers, fallbackAsset, fallbackAssetFolder, registry})` | Download one file holding all screens |
| `initializeFromAsset(path, {registry})` | Load one asset file holding all screens |
| `loadFromJson(string, {registry})` | Load screens from a JSON string |
| `refresh()` | Reload screens from the same source |
| `open(name, {context, replace})` | Open a screen |
| `navigatorKey` | Give to `MaterialApp` for navigation from JSON |
| `screenNames`, `has(name)`, `screen(name)` | Inspect loaded screens |
| `isLoading`, `error`, `changes` | Loading state and change notifications |

### `JsonScreen`

| Parameter | Description |
|---|---|
| `name` | The screen to show |
| `loadingBuilder` | Widget shown while loading (default: spinner) |
| `errorBuilder` | Widget shown on error (default: `ErrorWidget`) |

### `RenderingPage`

| Parameter | Description |
|---|---|
| `jsonString` | The JSON of one screen |
| `registry` | Custom `JsonWidgetRegistry` (optional) |
| `errorBuilder` | Widget shown for invalid JSON (optional) |

Full API docs: [pub.dev/documentation/fetch_json_pages](https://pub.dev/documentation/fetch_json_pages/latest/).

---

## FAQ

**Can I update screens without publishing a new app version?**
Yes. Load screens from your server with `initializeFromFolder` or `initialize`. Edit the JSON on the server and users get it the next time the app starts or calls `refresh()`.

**What happens if the user is offline?**
Pass `fallbackAssetFolder` (or `fallbackAsset`) and the screens bundled in the app are used instead.

**Which json_dynamic_widget version does this use?**
Version 8.x. Use `fetch_json_pages` 0.0.1 if you're on an older json_dynamic_widget.

**Can I mix JSON screens with normal Flutter screens?**
Yes. `JsonScreen` is a normal widget, so you can push it, embed it, or navigate from it to any Dart screen.

---

## Contributing

Issues and pull requests are welcome on [GitHub](https://github.com/shariffriffu/fetch_json_pages/issues).

## License

BSD 3-Clause. See [LICENSE](https://github.com/shariffriffu/fetch_json_pages/blob/main/LICENSE).
