import 'package:flutter/widgets.dart';

import 'package:get/get.dart';
import 'package:lyric_flow/app/data/models/music_player.dart';
import 'package:lyric_flow/l10n/de_de.dart';
import 'package:lyric_flow/l10n/en_us.dart';
import 'package:lyric_flow/l10n/es_es.dart';
import 'package:lyric_flow/l10n/fr_fr.dart';
import 'package:lyric_flow/l10n/it_it.dart';
import 'package:lyric_flow/l10n/ja_jp.dart';
import 'package:lyric_flow/l10n/ko_kr.dart';
import 'package:lyric_flow/l10n/pt_br.dart';
import 'package:lyric_flow/l10n/ru_ru.dart';
import 'package:lyric_flow/l10n/zh_cn.dart';
import 'package:lyric_flow/l10n/zh_tw.dart';

export 'package:get/get.dart' show Trans;
export 'package:lyric_flow/l10n/zh_cn.dart';

enum AppLanguage {
  system(AppText.followSystem, 'system', null),
  chinese('简体中文', 'zh', Locale('zh', 'CN')),
  traditional('繁體中文', 'zh-Hant', Locale('zh', 'TW')),
  english('English', 'en', Locale('en', 'US')),
  japanese('日本語', 'ja', Locale('ja', 'JP')),
  korean('한국어', 'ko', Locale('ko', 'KR')),
  spanish('Español', 'es', Locale('es', 'ES')),
  french('Français', 'fr', Locale('fr', 'FR')),
  german('Deutsch', 'de', Locale('de', 'DE')),
  portuguese('Português (Brasil)', 'pt', Locale('pt', 'BR')),
  italian('Italiano', 'it', Locale('it', 'IT')),
  russian('Русский', 'ru', Locale('ru', 'RU'));

  const AppLanguage(this.label, this.code, this._locale);
  final String label;
  final String code;
  final Locale? _locale;

  static final supportedLocales = values
      .map((l) => l._locale)
      .whereType<Locale>()
      .toList(growable: false);

  static AppLanguage fromCode(Object? code) =>
      values.firstWhere((item) => item.code == code, orElse: () => system);

  static Locale resolve(List<Locale> preferences) {
    for (final preferred in preferences) {
      if (preferred.languageCode == 'zh') {
        final useTraditional = switch (preferred.scriptCode) {
          'Hant' => true,
          null => const {'TW', 'HK', 'MO'}.contains(preferred.countryCode),
          _ => false,
        };
        return useTraditional ? traditional.locale : chinese.locale;
      }
      for (final supported in supportedLocales) {
        if (preferred.languageCode == supported.languageCode) return supported;
      }
    }
    return english.locale;
  }

  Locale get locale =>
      _locale ?? resolve(WidgetsBinding.instance.platformDispatcher.locales);

  // The overlay needs the resolved language, including the Chinese script.
  String get resolvedCode => this == system ? fromLocale(locale).code : code;

  static AppLanguage fromLocale(Locale locale) =>
      values.firstWhere((item) => item._locale == locale);

  bool apply() {
    final next = locale;
    if (Get.locale == next) return false;
    Get.locale = next;
    Get.appUpdate();
    return true;
  }
}

class AppTranslations extends Translations {
  static const catalogs = <AppLanguage, Map<String, String>>{
    AppLanguage.traditional: zhTW,
    AppLanguage.english: enUS,
    AppLanguage.japanese: jaJP,
    AppLanguage.korean: koKR,
    AppLanguage.spanish: esES,
    AppLanguage.french: frFR,
    AppLanguage.german: deDE,
    AppLanguage.portuguese: ptBR,
    AppLanguage.italian: itIT,
    AppLanguage.russian: ruRU,
  };

  static final _keys = {
    'zh_CN': _withPlayerNames({for (final text in enUS.keys) text: text}),
    for (final entry in catalogs.entries)
      entry.key.locale.toString(): _withPlayerNames(entry.value),
  };

  @override
  Map<String, Map<String, String>> get keys => _keys;

  static Map<String, String> _withPlayerNames(
    Map<String, String> translations,
  ) => {
    ...translations,
    for (final player in MusicPlayer.values.skip(1))
      for (final template in const [
        AppText.openApp,
        AppText.waitingApp,
        AppText.connectedApp,
      ])
        template.replaceFirst('@player', player.label): translations[template]!
            .replaceFirst(
              '@player',
              translations[player.label] ?? player.label,
            ),
  };

  static Map<String, String> get menu => {
    for (final key in const [
      AppText.performance,
      AppText.resetStats,
      AppText.quit,
      AppText.settings,
      AppText.lyrics,
      AppText.dockSpectrum,
      AppText.slowFrames,
      AppText.peak,
      AppText.stalls,
      AppText.waitingFrames,
      AppText.appSettings,
    ])
      key: key.tr,
  };
}

String localizedAudio(String message) {
  if (!message.startsWith('音频不可用 (')) return message;
  final code = RegExp(r'\((-?\d+)\)').firstMatch(message)?.group(1);
  return code == null ? message : AppText.audioError.trParams({'code': code});
}
