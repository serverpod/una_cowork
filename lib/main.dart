import 'package:disco/disco.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:una/una.dart';
import 'package:una_cowork/app_state.dart';
import 'package:una_cowork/navigation.dart';
import 'package:una_cowork/session.dart';
import 'package:una_cowork/shell.dart';

export 'package:una_cowork/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SolidartConfig.devToolsEnabled = false;
  // Cards and lists have their own menus on a right click; the browser's
  // would open over them.
  if (kIsWeb) await BrowserContextMenu.disableContextMenu();
  // una bundles no fonts. Fetch the app's face before the first frame, so
  // it does not open in the fallback font and then reflow; and load Liquid
  // Glass's shaders, so the first glass surfaces are not a frame late.
  await Future.wait([
    loadAppFont(timeout: const Duration(seconds: 3)),
    LiquidGlass.initialize(),
  ]);
  runApp(const App());
}

/// The weights the text roles use, fetched up front so the text reflows
/// once rather than once per weight.
const _weights = [
  FontWeight.w400,
  FontWeight.w500,
  FontWeight.w600,
  FontWeight.w700,
  FontWeight.w800,
];

/// Every text role in Manrope: geometric and calm, with figures that line
/// up in a table and a bold that holds a board's titles together. One
/// object for the whole run; the method is a static tear-off, so the theme
/// compares equal however often it is built.
final appTextTheme = UnaTextTheme.fromGoogleFont(GoogleFonts.manrope);

/// Fetches the faces and completes once they are registered, or when
/// fetching fails or is disabled (offline, tests): the text then renders in
/// the fallback face.
Future<void> loadAppFont({
  Duration timeout = const Duration(seconds: 5),
}) async {
  try {
    for (final weight in _weights) {
      GoogleFonts.manrope(fontWeight: weight);
    }
    appTextTheme;
    await GoogleFonts.pendingFonts().timeout(timeout);
  } on Object {
    // Keep the fallback.
  }
}

/// The brand colour: an emerald, the green of a done column — calm and
/// productive, and deep enough to carry white text.
const brandSeed = Color(0xFF0E9F6E);

/// The greys lean neutral-cool, so the emerald and the boards' photographs
/// carry the colour.
const brandNeutral = Color(0xFF6B7280);

final _lightScheme = UnaColorScheme.fromSeed(brandSeed, neutral: brandNeutral);
final _darkScheme = UnaColorScheme.fromSeed(
  brandSeed,
  neutral: brandNeutral,
  brightness: Brightness.dark,
);

/// The package's default look (Fluid: soft glass, large radii, lively
/// motion) on the brand colours, built once per setting: an unequal theme
/// per build would be a theme change on every rebuild.
UnaThemeData themeFor(Brightness brightness, LiquidGlassMode mode) =>
    _themes[(brightness, mode)] ??= UnaThemeData(
      colorScheme: brightness == Brightness.dark ? _darkScheme : _lightScheme,
      textTheme: appTextTheme,
      liquidGlass: mode == LiquidGlassMode.auto
          ? null
          : LiquidGlassTheme(mode: mode),
    );

final _themes = <(Brightness, LiquidGlassMode), UnaThemeData>{};

/// Every app-level provider: the settings, the shell's destination and
/// board, and the session. They sit above [UnaApp], so every route can read
/// them.
final coworkProviders = <InstantiableProvider>[
  ...appProviders,
  destinationProvider,
  openBoardProvider,
  sessionProvider,
];

/// Una Cowork: fictional team boards built from una's widgets.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      providers: coworkProviders,
      child: SignalBuilder(
        builder: (context, _) {
          final themeMode = themeModeProvider.of(context).value;
          final textScale = textScaleProvider.of(context).value;
          final glass = liquidGlassProvider.of(context).value;
          return UnaApp(
            title: 'Una Cowork',
            debugShowCheckedModeBanner: false,
            themeMode: themeMode,
            theme: themeFor(Brightness.light, glass),
            darkTheme: themeFor(Brightness.dark, glass),
            home: const CoworkShell(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            ),
          );
        },
      ),
    );
  }
}
