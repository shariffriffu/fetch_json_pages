## 0.1.0

- New `JsonPages`: loads a whole folder of screen JSON files once and opens them by name.
  - `initializeFromAssetFolder('assets/json/')` loads every `.json` file in an asset folder.
  - `initializeFromFolder(baseUrl: ...)` downloads a folder of screen files from your server.
  - `initialize(url: ...)` downloads one file holding all screens.
- New `JsonScreen` widget: shows a screen by name, with loading and error states.
- JSON buttons can open other screens with `${open_screen('name')}` and go back with `${close_screen()}`.
- Optional offline fallback to a bundled asset folder, auth headers, and `JsonPages.refresh()`.
- Fixed the README example (`RenderingPage`, not `renderingPage`).
- Added API documentation and an `example/` app.
- Added optional `registry` and `errorBuilder` parameters to `RenderingPage`.
- Invalid JSON now shows an error widget instead of crashing.
- The page re-renders when `jsonString` changes.
- Fixed lint warnings and added tests.

## 0.0.2

- Render page using json_dynamic_widget version 8.0.0.

## 0.0.1

- Render page using json_dynamic_widget versions below 8.0.0.
