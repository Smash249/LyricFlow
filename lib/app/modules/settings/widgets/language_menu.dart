import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class LanguageMenu extends StatelessWidget {
  const LanguageMenu(this.selected, this.onChanged, {super.key});
  final AppLanguage selected;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) {
    final motion = !MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 35,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  AppText.language.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Semantics(
              label: AppText.language.tr,
              child: ShadSelect<AppLanguage>(
                key: ValueKey(selected),
                initialValue: selected,
                minWidth: 0,
                maxHeight: 380,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: const ShadDecoration(color: Color(0xff25272d)),
                effects: motion ? ComponentTheme.menuEffects : const [],
                popoverReverseDuration: motion ? 100.ms : Duration.zero,
                trailing: const Icon(
                  LucideIcons.chevronDown,
                  size: 14,
                  color: quiet,
                ),
                selectedOptionBuilder: (_, language) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    language.label.tr,
                    style: const TextStyle(fontSize: 13, color: mint),
                  ),
                ),
                onChanged: (language) {
                  if (language != null && language != selected) {
                    onChanged(language);
                  }
                },
                options: [
                  for (final language in AppLanguage.values)
                    ShadOption(
                      value: language,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      selectedBackgroundColor: const Color(0xff29413f),
                      child: Text(
                        language.label.tr,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
