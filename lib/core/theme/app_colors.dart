// Colors were consolidated into app_theme.dart. This file re-exports so old
// `import 'app_colors.dart'` paths keep working. Prefer importing app_theme.dart
// directly and reading semantic tokens via `context.rr` / `Theme.of(context)`.
export 'app_theme.dart' show AppColors, RRColors, RRColorsX;
