import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'data/database.dart';
import 'data/legacy_migration.dart';
import 'data/trip_repository.dart';
import 'l10n/lang.dart';
import 'screens/home/home_screen.dart';
import 'screens/share/account_section.dart';
import 'screens/share/welcome_login.dart';
import 'services/journey_seen.dart';
import 'services/mapbox.dart';
import 'services/marks.dart';
import 'services/media_files.dart';
import 'services/world.dart';
import 'state/app_settings.dart';
import 'state/home_store.dart';
import 'sync/account.dart';
import 'widgets/apple_slider.dart';
import 'widgets/language_popup.dart';
import 'widgets/motion.dart';
import 'widgets/liquid_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final files = await MediaFiles.init();
  await World.load();
  await MarkCatalog.load();
  initMapbox();
  final repo = TripRepository(AppDatabase());
  final prefs = await SharedPreferences.getInstance();
  JourneySeen.instance.init(prefs);
  // 처음 실행이면 예전 JSON 데이터를 옮기거나 예시 여행을 넣는다
  await FirstRun.run(prefs, repo, files);
  await FirstRun.backfillSamplePlaces(prefs, repo);
  final store = await HomeStore.open(repo, files: files, prefs: prefs);
  final settings = AppSettings(prefs);
  // 화면 언어: 설정에서 고른 언어, 없으면 기기 언어
  L10n.resolve(settings.language);
  settings.addListener(() => L10n.apply(settings.language));
  // 로그인·동기화(선택). 서버 설정이 없거나 오프라인이어도 앱은 기기 안에서 그대로 돈다.
  final account = AccountController(
    repo: repo,
    files: files,
    profileName: () => settings.name,
    onProfileName: (n) {
      if (settings.name.isEmpty) settings.update((s) => s.name = n);
    },
  );
  settings.addListener(account.profileChanged);
  try {
    await account.start();
  } catch (e, s) {
    FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s, library: 'stamply', context: ErrorDescription('로그인 준비 중')));
  }
  runApp(StamplyApp(store: store, settings: settings, account: account, prefs: prefs));
}

class StamplyApp extends StatelessWidget {
  const StamplyApp({super.key, required this.store, required this.settings, required this.account, this.prefs});
  final HomeStore store;
  final SharedPreferences? prefs;
  final AppSettings settings;
  final AccountController account;

  static ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    // 애플처럼 무채색 포인트: 기본 단추·슬라이더·커서가 머티리얼 남보라 대신 검정(다크는 흰색)
    final ink = dark ? const Color(0xFFF5F5F7) : const Color(0xFF1D1D1F);
    final onInk = dark ? const Color(0xFF1D1D1F) : Colors.white;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D1D1F), brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.monochrome).copyWith(
        primary: ink,
        onPrimary: onInk,
        secondary: ink,
        onSecondary: onInk,
        surfaceTint: Colors.transparent,
      ),
      sliderTheme: appleSliderTheme(dark: dark),
      textSelectionTheme: TextSelectionThemeData(cursorColor: ink, selectionColor: ink.withValues(alpha: .18), selectionHandleColor: ink),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: ink),
      scaffoldBackgroundColor: dark ? const Color(0xFF111114) : const Color(0xFFF2F2F5),
      splashFactory: NoSplash.splashFactory,
      extensions: [dark ? LiquidGlassTheme.dark : LiquidGlassTheme.light],
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      child: AccountScope(
        account: account,
        child: HomeScope(
          store: store,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => MaterialApp(
              title: 'Stamply',
              debugShowCheckedModeBanner: false,
              locale: L10n.lang.locale,
              supportedLocales: [for (final l in AppLang.values) l.locale],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              themeMode: settings.themeMode,
              theme: _theme(Brightness.light),
              darkTheme: _theme(Brightness.dark),
              // 모션 줄이기: 앱 설정(없으면 기기 설정)을 화면 전체의 disableAnimations로 내려 준다
              builder: (context, child) {
                final mq = MediaQuery.of(context);
                Motion.reduce = settings.reducesMotion(mq.disableAnimations);
                // 언어를 바꾸면 이전 화면이 새 화면으로 천천히 녹아든다
                return MediaQuery(data: mq.copyWith(disableAnimations: Motion.reduce), child: LanguageCrossfade(child: child!));
              },
              // 처음 열면 로그인·회원가입 화면부터(건너뛰기 가능)
              home: FirstLaunchLogin(prefs: prefs, child: const AccountPrompt(child: HomeScreen())),
            ),
          ),
        ),
      ),
    );
  }
}
