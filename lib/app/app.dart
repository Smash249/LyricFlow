import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_theme.dart';
import 'package:lyric_flow/app/routes/app_pages.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart' show GlobalShadLocalizations;

class LyricFlow extends StatelessWidget {
  const LyricFlow({super.key});

  @override
  Widget build(BuildContext context) => GetMaterialApp(
    translations: AppTranslations(),
    locale: AppLanguage.system.locale,
    supportedLocales: AppLanguage.supportedLocales,
    // GetMaterialApp still uses Flutter SDK Material types.
    localizationsDelegates: const [
      GlobalShadLocalizations.delegate,
      // ignore: deprecated_member_use
      ...GlobalMaterialLocalizations.delegates,
    ],
    debugShowCheckedModeBanner: false,
    title: 'LyricFlow',
    theme: AppTheme.dark,
    initialRoute: AppPages.initial,
    getPages: AppPages.pages,
  );
}
