/// Download all your app's screens as JSON from a server and render them
/// with json_dynamic_widget.
///
/// * [JsonPages] downloads and stores the screens, and opens them by name.
/// * [JsonScreen] shows one screen by name.
/// * [RenderingPage] renders a single JSON string you already have.
library;

export 'src/fetch_json_pages.dart';
export 'src/json_pages.dart';
export 'src/json_screen.dart';
