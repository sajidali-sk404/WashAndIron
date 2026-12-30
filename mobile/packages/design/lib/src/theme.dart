import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Brand colours. Lime is a background for navy text, never text on white.
abstract final class Brand {
  static const navy = Color(0xFF0D1B36);
  static const blue = Color(0xFF2F54EB);
  static const lime = Color(0xFFC8F169);
  static const page = Color(0xFFF3F5FA);
  static const error = Color(0xFFB92B19);
  static const muted = Color(0xFF4A5875);
  static const line = Color(0xFFA9B5CF);
  static const soft = Color(0xFFEDF1FF);
  static const white = Color(0xFFFFFFFF);
}

const _plex = 'packages/design/PlexArabic';
const _readex = 'packages/design/ReadexPro';

TextStyle _heading(double size) => TextStyle(
  fontFamily: _readex,
  fontVariations: const [FontVariation('wght', 700)],
  fontWeight: FontWeight.w700,
  fontSize: size,
  height: 1.35,
  color: Brand.navy,
);

ThemeData brandTheme() {
  const body = TextStyle(
    fontFamily: _plex,
    color: Brand.navy,
    height: 1.5,
    letterSpacing: 0,
  );
  final text = TextTheme(
    headlineMedium: _heading(26),
    headlineSmall: _heading(22),
    titleLarge: _heading(19),
    titleMedium: body.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
    bodyLarge: body.copyWith(fontSize: 16),
    bodyMedium: body.copyWith(fontSize: 15),
    bodySmall: body.copyWith(fontSize: 14, color: Brand.muted),
    labelLarge: body.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
    labelMedium: body.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
  );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Brand.line, width: 1.5),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: _plex,
    scaffoldBackgroundColor: Brand.page,
    colorScheme: const ColorScheme.light(
      primary: Brand.blue,
      secondary: Brand.lime,
      onSecondary: Brand.navy,
      surface: Brand.white,
      onSurface: Brand.navy,
      onSurfaceVariant: Brand.muted,
      error: Brand.error,
      outline: Brand.line,
    ),
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.blue,
      foregroundColor: Brand.white,
      centerTitle: false,
      titleTextStyle: _heading(18).copyWith(color: Brand.white),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      toolbarHeight: 64,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            shape: const StadiumBorder(),
            textStyle: text.labelLarge,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ).copyWith(
            elevation: WidgetStateProperty.resolveWith(
              (s) =>
                  s.contains(WidgetState.disabled) ||
                      s.contains(WidgetState.pressed)
                  ? 0
                  : 4,
            ),
            shadowColor: WidgetStatePropertyAll(
              Brand.blue.withValues(alpha: 0.45),
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        foregroundColor: Brand.blue,
        side: const BorderSide(color: Brand.blue, width: 1.5),
        textStyle: text.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: Brand.blue,
        textStyle: text.titleMedium,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Brand.white,
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: const BorderSide(color: Brand.blue, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      errorMaxLines: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Brand.white,
      indicatorColor: Brand.lime,
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: Brand.navy)),
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(color: Brand.navy),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Brand.white,
      selectedColor: Brand.lime,
      checkmarkColor: Brand.navy,
      labelStyle: text.titleMedium,
      side: const BorderSide(color: Brand.line, width: 1.5),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.navy,
      contentTextStyle: text.bodyLarge?.copyWith(color: Brand.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Brand.white,
      titleTextStyle: _heading(20),
      contentTextStyle: text.bodyLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
  );
}

/// The app shell both apps use: brand theme, chosen language, one router.
class BrandApp extends StatelessWidget {
  const BrandApp({
    required this.language,
    required this.title,
    this.router,
    this.home,
    super.key,
  });
  final String language;
  final String Function(AppLocalizations) title;
  final RouterConfig<Object>? router;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    String name(BuildContext c) => title(c.tr);
    return router == null
        ? MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brandTheme(),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateTitle: name,
            home: home,
          )
        : MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: brandTheme(),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateTitle: name,
            routerConfig: router,
          );
  }
}
