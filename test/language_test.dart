import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/app.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';

import 'package:shadcn_ui/shadcn_ui.dart';

import 'settings_finders.dart';

void main() {
  test(
    'Resolves supported languages in system order with English fallback',
    () {
      expect(
        AppLanguage.resolve(const [
          Locale('fr'),
          Locale('zh', 'TW'),
          Locale('en'),
        ]),
        AppLanguage.french.locale,
      );
      expect(
        AppLanguage.resolve(const [Locale('en', 'GB'), Locale('zh')]),
        AppLanguage.english.locale,
      );
      expect(
        AppLanguage.resolve(const [Locale('xx')]),
        AppLanguage.english.locale,
      );
      expect(AppLanguage.resolve(const []), AppLanguage.english.locale);
      expect(AppLanguage.fromCode('system'), AppLanguage.system);
    },
  );

  test('All locales preserve keys, placeholders and preferred script', () {
    final catalogs = AppTranslations.catalogs;
    final base = catalogs[AppLanguage.english]!;
    final placeholders = RegExp(r'@[a-z]+');
    for (final language in AppLanguage.values.skip(1)) {
      expect(AppLanguage.resolve([language.locale]), language.locale);
      expect(AppLanguage.fromCode(language.code), language);
      if (language == AppLanguage.chinese) continue;
      final values = catalogs[language]!;
      expect(values.keys, unorderedEquals(base.keys));
      for (final entry in values.entries) {
        expect(entry.value.trim(), isNotEmpty);
        expect(
          placeholders.allMatches(entry.value).map((m) => m[0]),
          placeholders.allMatches(entry.key).map((m) => m[0]),
          reason: '$language ${entry.key}',
        );
      }
    }
    expect(
      AppLanguage.resolve(const [
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'CN',
        ),
      ]),
      AppLanguage.traditional.locale,
    );
    expect(
      AppLanguage.resolve(const [
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'HK',
        ),
      ]),
      AppLanguage.chinese.locale,
    );
    expect(
      AppLanguage.resolve(const [Locale('pt', 'PT')]),
      AppLanguage.portuguese.locale,
    );
  });

  testWidgets('Switch languages live and restore the saved language', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [
      Locale("zh", "CN"),
    ];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final messenger = tester.binding.defaultBinaryMessenger;
    Map settings = {}, menu = {}, snapshot = {};
    messenger.setMockMethodCallHandler(bridge, (call) async {
      if (call.method == 'init') return settings;
      if (call.method == 'save') settings = call.arguments;
      if (call.method == 'localize') menu = call.arguments;
      if (call.method == 'snapshot') snapshot = call.arguments;
      return null;
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(758, 650);
    addTearDown(tester.view.reset);

    Future<void> choose(String label) async {
      expect(find.byIcon(Icons.language_rounded), findsNothing);
      final picker = find.byType(ShadSelect<AppLanguage>);
      expect(
        tester.getRect(find.text(AppText.language.tr)).right,
        lessThan(tester.getRect(picker).left),
      );
      await tester.tap(picker);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final option = find.descendant(
        of: find.byType(ShadOption<AppLanguage>),
        matching: find.text(label),
      );
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    }

    await tester.pumpWidget(const LyricFlow());
    await tester.pump();
    final session = Get.find<PlaybackController>();
    expect(session.language, AppLanguage.system);
    session.overlayVisible = true;
    session.locked = true;
    session.look.font = 27;
    expect(find.text('字号'), findsOneWidget);
    expect('请打开网易云音乐'.tr, '请打开网易云音乐');
    await choose('English');
    expect(find.text('Size'), findsOneWidget);
    expect(find.text('Unlock'), findsOneWidget);
    expect(settingsHint('Line transition duration: 420 ms'), findsOneWidget);
    expect(Get.find<PlaybackController>(), same(session));
    expect(session.look.font, 27);
    expect(settings['language'], 'en');
    expect(snapshot['language'], 'en');
    expect(menu['退出'], 'Quit');
    expect('请打开网易云音乐'.tr, 'Open NetEase Music');
    expect('已接入QQ 音乐音频'.tr, 'Connected to QQ Music');
    expect(
      Localizations.localeOf(tester.element(find.text('Size'))),
      AppLanguage.english.locale,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const LyricFlow());
    await tester.pump();
    await tester.pump();
    expect(find.text('Size'), findsOneWidget);
    await choose('简体中文');
    expect(find.text('字号'), findsOneWidget);
    expect(settings['language'], 'zh');
    expect(menu['退出'], '退出');
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('en', 'GB')];
    await tester.pump();
    expect(find.text('字号'), findsOneWidget);
    await choose('跟随系统');
    expect(settings['language'], 'system');
    expect(find.text('Size'), findsOneWidget);
    final restored = Get.find<PlaybackController>();
    restored.overlayVisible = true;
    dispatcher.localesTestValue = const [Locale('zh', 'HK')];
    await tester.pump();
    await tester.pump();
    expect(find.text('字級'), findsOneWidget);
    expect(snapshot['language'], 'zh-Hant');
    expect(menu['退出'], '結束');
    restored.locked = true;
    for (final item in AppTranslations.catalogs.entries) {
      await choose(item.key.label);
      expect(settings['language'], item.key.code);
      expect(snapshot['language'], item.key.code);
      expect(menu['退出'], item.value[AppText.quit]);
      expect(settingsHint(item.value[AppText.previousTrack]!), findsOneWidget);
      expect(
        settingsHint(item.value[AppText.speedHint]!.replaceAll('@ms', '420')),
        findsOneWidget,
      );
    }
    await choose(AppText.followSystem.tr);
    restored.changeSettings(() => restored.look.font = 28);
    await tester.pump();
    expect(settings['language'], 'system');
    await tester.pumpWidget(const SizedBox());
  });
}
