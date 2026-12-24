import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';

class LanguageMenu extends StatelessWidget {
  const LanguageMenu(this.selected, this.onChanged, {super.key});
  final AppLanguage selected;
  final ValueChanged<AppLanguage> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<AppLanguage>(
    tooltip: AppText.language.tr,
    position: PopupMenuPosition.under,
    constraints: const BoxConstraints(minWidth: 200),
    initialValue: selected,
    onSelected: onChanged,
    icon: const Icon(Icons.language_rounded, size: 18, color: quiet),
    itemBuilder: (_) => [
      for (final language in AppLanguage.values)
        PopupMenuItem(
          value: language,
          height: 36,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  language.label.tr,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (selected == language)
                const Icon(Icons.check_rounded, size: 16, color: mint),
            ],
          ),
        ),
    ],
  );
}
