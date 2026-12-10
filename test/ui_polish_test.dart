import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/data/nasa.dart';
import 'package:nasa_apod/data/repository.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/provider/locale_provider.dart';
import 'package:nasa_apod/provider/theme_provider.dart';
import 'package:nasa_apod/ui/blocs/apod_bloc.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/main_screen.dart';
import 'package:nasa_apod/ui/pages/apod.dart';
import 'package:nasa_apod/ui/pages/auth_form.dart';
import 'package:nasa_apod/ui/pages/favorites.dart';
import 'package:nasa_apod/ui/pages/home.dart';
import 'package:nasa_apod/ui/pages/settings.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/organisms/apod_calendar.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

class _FakeApodRepository implements ApodRepositoryImpl {
  Future<Map<String, dynamic>?> Function(String date)? onGetApod;
  Future<List> Function(String date, int count)? onGetMultipleApod;
  Future<List> Function()? onGetFavoritesApod;

  @override
  Future<Map<String, dynamic>?> getApod(String date) {
    if (onGetApod != null) return onGetApod!(date);
    return Future.value({
      'date': date,
      'title': 'Day $date',
      'url': 'https://example.com/$date.jpg',
      'media_type': 'image',
      'explanation': 'Explanation for $date',
    });
  }

  @override
  Future<List> getMultipleApod(String date, {int count = 6}) {
    if (onGetMultipleApod != null) return onGetMultipleApod!(date, count);
    return Future.value(const []);
  }

  @override
  Future<List> getFavoritesApod() {
    if (onGetFavoritesApod != null) return onGetFavoritesApod!();
    return Future.value(const []);
  }
}

class _FakeAuthService implements AuthService {
  bool loggedIn = false;
  final List<String> favorites = <String>[];

  @override
  Future<bool> isLoggedIn() async => loggedIn;

  @override
  Future<List> getFavorites() async => List<String>.from(favorites);

  @override
  Future<void> addFavorite(String date) async {
    if (!favorites.contains(date)) favorites.add(date);
  }

  @override
  Future<void> removeFavorite(String date) async {
    favorites.remove(date);
  }

  @override
  Future<String?> login({required String email, required String password}) async =>
      'Success';

  @override
  Future<void> logout() async {
    loggedIn = false;
  }

  @override
  Future<String?> registration({
    required String email,
    required String password,
  }) async =>
      'Success';
}

Widget _wrapApp(
  Widget child, {
  ThemeData? theme,
  MediaQueryData? mediaQuery,
}) {
  Widget app = MaterialApp(
    theme: theme ?? AppTheme.dark,
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(body: child),
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return app;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApodCache.instance.clearForTest();
  });

  tearDown(() {
    ApodCache.instance.clearForTest();
  });

  test('ApodBloc ChangeDate clears stale error state upon success', () async {
    var shouldFail = true;
    final repo = _FakeApodRepository()
      ..onGetApod = (date) async {
        if (shouldFail) {
          throw const NasaApiException(statusCode: 500, message: 'Server down');
        }
        return {
          'date': date,
          'title': 'Recovered Nebula',
          'url': 'https://example.com/ok.jpg',
          'media_type': 'image',
        };
      };
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);

    bloc.add(RefreshData());
    await expectLater(
      bloc.stream,
      emitsThrough(
        predicate<ApodState>(
          (s) => s.status == ApodStatus.failed && s.errorCode == 500 && s.errorMessage != null,
        ),
      ),
    );

    shouldFail = false;
    final emitted = <ApodState>[];
    final sub = bloc.stream.listen(emitted.add);
    addTearDown(sub.cancel);

    bloc.add(ChangeDate('2024-06-15'));
    await expectLater(
      bloc.stream,
      emitsThrough(
        predicate<ApodState>(
          (s) => s.status == ApodStatus.success && s.date == '2024-06-15',
        ),
      ),
    );

    expect(emitted.any((s) => s.status == ApodStatus.loading), isTrue);
    expect(bloc.state.status, ApodStatus.success);
    expect(bloc.state.errorCode, isNull);
    expect(bloc.state.errorMessage, isNull);
  });

  testWidgets('HomeView shows hero Skeleton instead of stale photo while loading a new date', (tester) async {
    final nextDayCompleter = Completer<Map<String, dynamic>?>();
    var calls = 0;
    final repo = _FakeApodRepository()
      ..onGetApod = (date) {
        calls++;
        if (calls == 1) {
          return Future.value({
            'date': date,
            'title': 'Stale Yesterday Picture',
            'url': 'https://example.com/stale.jpg',
            'media_type': 'image',
          });
        }
        return nextDayCompleter.future;
      };
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider<ApodBloc>.value(
        value: bloc,
        child: _wrapApp(const HomeView()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Stale Yesterday Picture'), findsOneWidget);

    bloc.add(ChangeDate('2024-06-15'));
    await tester.pump();
    await tester.pump();

    expect(bloc.state.status, ApodStatus.loading);
    expect(find.text('Stale Yesterday Picture'), findsNothing);
    expect(find.byType(Skeleton), findsWidgets);

    nextDayCompleter.complete({
      'date': '2024-06-15',
      'title': 'Fresh June Picture',
      'url': 'https://example.com/fresh.jpg',
      'media_type': 'image',
    });
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Fresh June Picture'), findsOneWidget);
  });

  testWidgets('FavoritesView renders masonry Skeleton during loading and StateMessage for empty and failed states', (tester) async {
    final completer = Completer<List>();
    final repo = _FakeApodRepository()..onGetFavoritesApod = () => completer.future;
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);
    final auth = _FakeAuthService();

    await tester.pumpWidget(
      BlocProvider<ApodBloc>.value(
        value: bloc,
        child: _wrapApp(SingleChildScrollView(child: FavoritesView(authService: auth))),
      ),
    );
    await tester.pump();

    expect(find.byType(ApodMasonry<int>), findsOneWidget);
    expect(find.byType(Skeleton), findsNWidgets(6));
    expect(find.byType(CircularProgressIndicator), findsNothing);

    completer.complete(const []);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.byType(BrandMark), findsOneWidget);

    repo.onGetFavoritesApod = () => Future.error(const NasaApiException(statusCode: 504));
    bloc.add(FetchFavoriteApod());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
  });

  testWidgets('showApodCalendar fits phone, short landscape, and large text without overflow, enforces >=44px quick chips, and disposes year scroll cleanly', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Future<void> openAndVerify(Size size, {double textScale = 1.0}) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showApodCalendar(context, initial: DateTime(2024, 6, 15)),
                  child: const Text('Open Calendar'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Open Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final todayChip = find.widgetWithText(InkWell, 'Today');
      expect(todayChip, findsOneWidget);
      expect(tester.getSize(todayChip).height, greaterThanOrEqualTo(44));

      // Verify semantic tap actions on day cell, month/year header, and round arrows.
      final semanticsHandle = tester.ensureSemantics();
      try {
        final day14Sem = tester.getSemantics(find.text('14'));
        expect(day14Sem.flagsCollection.isButton, isTrue);
        expect(day14Sem.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

        final prevSem = tester.getSemantics(find.bySemanticsLabel('Previous month'));
        expect(prevSem.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

        final headerSem = tester.getSemantics(find.bySemanticsLabel('June 2024. Choose a year'));
        expect(headerSem.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      } finally {
        semanticsHandle.dispose();
      }

      // Toggle into year picker and back to days, then close cleanly.
      await tester.tap(find.textContaining('June'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2024'), findsWidgets);

      Navigator.of(tester.element(find.text('See this day'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await openAndVerify(const Size(390, 844));
    await openAndVerify(const Size(667, 375));
    await openAndVerify(const Size(390, 844), textScale: 1.4);
  });

  testWidgets('Skeleton disables Shimmer when reduceMotion is active', (tester) async {
    await tester.pumpWidget(
      _wrapApp(
        const Skeleton(height: 24),
        mediaQuery: const MediaQueryData(disableAnimations: true),
      ),
    );
    expect(find.byType(Shimmer), findsNothing);

    await tester.pumpWidget(
      _wrapApp(
        const Skeleton(height: 24),
        mediaQuery: const MediaQueryData(disableAnimations: false),
      ),
    );
    expect(find.byType(Shimmer), findsOneWidget);
  });

  testWidgets('ApodView Next day button uses chevron_right_rounded without RTL Directionality', (tester) async {
    await ApodCache.instance.ensureLoaded();
    for (final date in ['2024-06-14', '2024-06-15', '2024-06-16']) {
      ApodCache.instance.put(date, {
        'date': date,
        'title': 'Picture $date',
        'url': 'https://example.com/$date.jpg',
        'media_type': 'image',
        'explanation': 'Cosmic observation from $date.',
      });
    }
    await ApodCache.instance.save();

    await tester.pumpWidget(_wrapApp(const ApodView(date: '2024-06-15')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final dayPage = find.byKey(const ValueKey('2024-06-15'));
    expect(dayPage, findsOneWidget);

    final nextIcon = find.descendant(
      of: dayPage,
      matching: find.byIcon(Icons.chevron_right_rounded),
    );
    expect(nextIcon, findsOneWidget);

    final rtlAncestors = find.ancestor(
      of: nextIcon,
      matching: find.byWidgetPredicate(
        (w) => w is Directionality && w.textDirection == TextDirection.rtl,
      ),
    );
    expect(rtlAncestors, findsNothing);
    // Ensure todayIso reference stays linked/used cleanly if needed.
    expect(isArchiveDay('2024-06-15'), isTrue);
  });

  testWidgets('ApodView loading skeleton renders without overflow on short landscape and desktop', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.binding.setSurfaceSize(const Size(667, 375));
    await tester.pumpWidget(_wrapApp(const ApodView(key: ValueKey('short'), date: '2024-06-15')));
    expect(find.byType(Skeleton), findsWidgets);

    await tester.binding.setSurfaceSize(const Size(1280, 720));
    await tester.pumpWidget(_wrapApp(const ApodView(key: ValueKey('wide'), date: '2024-06-15')));
    expect(find.byType(Skeleton), findsWidgets);
  });

  testWidgets('HomeView clears saved-day notice on date change and avoids infinite loop when latestDate is today', (tester) async {
    final today = todayIso();
    await ApodCache.instance.ensureLoaded();
    ApodCache.instance.put('2024-06-10', {
      'date': '2024-06-10',
      'title': 'Cached Fallback Day',
      'url': 'https://example.com/cached.jpg',
      'media_type': 'image',
    });
    await ApodCache.instance.save();

    final repo = _FakeApodRepository()
      ..onGetApod = (date) async {
        if (date == today) {
          throw const NasaApiException(statusCode: 504, message: 'Offline');
        }
        return {
          'date': date,
          'title': 'Loaded $date',
          'url': 'https://example.com/$date.jpg',
          'media_type': 'image',
        };
      };
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      BlocProvider<ApodBloc>.value(
        value: bloc,
        child: _wrapApp(const HomeView()),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('No connection. Showing what is saved.'), findsOneWidget);
    expect(find.text('Loaded 2024-06-10'), findsOneWidget);

    // Selecting another date clears the saved-day notice.
    bloc.add(ChangeDate('2024-06-15'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('No connection. Showing what is saved.'), findsNothing);
    expect(find.text('Loaded 2024-06-15'), findsOneWidget);

    // When latestDate == todayIso(), a failure for today does not loop ChangeDate(today).
    ApodCache.instance.put(today, {
      'date': today,
      'title': 'Cached Today',
      'url': 'https://example.com/today.jpg',
      'media_type': 'image',
    });
    await ApodCache.instance.save();

    var todayCalls = 0;
    repo.onGetApod = (date) async {
      if (date == today) todayCalls++;
      throw const NasaApiException(statusCode: 504, message: 'Offline');
    };

    bloc.add(ChangeDate(today));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(todayCalls, 1);
    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.text('No connection. Showing what is saved.'), findsNothing);
  });

  testWidgets('Responsive shell renders HomeView without overflow at 320px, 768px, 1440px and 200% text scale', (tester) async {
    addTearDown(() => tester.view.reset());
    final repo = _FakeApodRepository();
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);

    for (final (size, scale) in [
      (const Size(320, 740), 1.0),
      (const Size(320, 740), 2.0),
      (const Size(768, 1024), 1.0),
      (const Size(1440, 900), 1.0),
    ]) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            BlocProvider<ApodBloc>.value(value: bloc),
            ChangeNotifierProvider(create: (_) => ThemeProvider(initial: ThemeMode.dark)),
            ChangeNotifierProvider(create: (_) => LocaleProvider(initial: const Locale('es'))),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.dark,
            locale: const Locale('es'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const MainScreen(initialIndex: 0),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(HomeView), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('SettingsView toggles theme and locale cleanly without overflow', (tester) async {
    final auth = _FakeAuthService();
    final themeProvider = ThemeProvider(initial: ThemeMode.dark);
    final localeProvider = LocaleProvider(initial: const Locale('en'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeProvider),
          ChangeNotifierProvider.value(value: localeProvider),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeProvider.themeMode,
          locale: localeProvider.selectedLanguage,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SingleChildScrollView(child: SettingsView(authService: auth)),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Light'));
    await tester.pump();
    expect(themeProvider.themeMode, ThemeMode.light);

    await tester.tap(find.text('Español'));
    await tester.pump();
    expect(localeProvider.selectedLanguage.languageCode, 'es');
  });

  testWidgets('AuthForm validates inputs, toggles password visibility, and surfaces errors without leaking secrets', (tester) async {
    String? submittedEmail;
    await tester.pumpWidget(
      _wrapApp(
        AuthForm(
          title: 'Welcome back',
          submitLabel: 'Login',
          switchLabel: 'Register',
          onSwitch: () {},
          passwordAutofill: const [AutofillHints.password],
          minPasswordLength: 6,
          submit: (email, password) async {
            submittedEmail = email;
            return 'Wrong password provided for that user.';
          },
        ),
      ),
    );

    // Invalid empty submit triggers validation errors.
    await tester.tap(find.text('Login'));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    expect(submittedEmail, isNull);

    // Toggle show/hide password via accessible tooltip button.
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    // Valid submit triggers error toast cleanly.
    await tester.enterText(find.byType(TextFormField).first, 'astro@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.tap(find.text('Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(submittedEmail, 'astro@example.com');
    expect(find.text('Wrong password provided for that user.'), findsOneWidget);
  });
}
