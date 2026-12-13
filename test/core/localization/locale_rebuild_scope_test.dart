import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/localization/locale_rebuild_scope.dart';

import '../../helpers/file_translations_loader.dart';

/// Const, context-independent widget: without [LocaleRebuildScope] it would
/// keep the previous language after a live switch.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => Text('options.title'.tr());
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => taps++),
    child: Text('taps:$taps'),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('re-translates const widgets on a live locale switch and keeps '
      'state', (tester) async {
    late BuildContext appContext;
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('uk')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        saveLocale: false,
        assetLoader: const FileTranslationsLoader(),
        child: Builder(
          builder: (context) {
            appContext = context;
            return MaterialApp(
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              builder: (context, child) =>
                  LocaleRebuildScope(child: child ?? const SizedBox()),
              home: const Scaffold(
                body: Column(children: [_Title(), _Counter()]),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Options'), findsOneWidget);

    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(find.text('taps:1'), findsOneWidget);

    await appContext.setLocale(const Locale('uk'));
    await tester.pumpAndSettle();

    expect(find.text('Налаштування'), findsOneWidget);
    expect(find.text('taps:1'), findsOneWidget);
  });
}
