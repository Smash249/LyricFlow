import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/modules/lyrics_search/controllers/lyrics_search_controller.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SourcePicker extends StatelessWidget {
  const SourcePicker(this.controller, {super.key});
  final LyricsSearchController controller;

  @override
  Widget build(BuildContext context) {
    final busy = controller.phase == SearchPhase.searching;
    final motion = !MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 40,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ShadSelect<String>(
              minWidth: 0,
              initialValue: controller.source,
              onChanged: controller.changeSource,
              decoration: const ShadDecoration(color: Color(0xff26282f)),
              trailing: const Icon(
                LucideIcons.chevronsUpDown,
                size: 15,
                color: quiet,
              ),
              effects: motion ? ComponentTheme.menuEffects : const [],
              popoverReverseDuration: motion
                  ? const Duration(milliseconds: 100)
                  : Duration.zero,
              selectedOptionBuilder: (_, source) => _label(source),
              options: [
                for (final source in controller.sourceLabels)
                  ShadOption(
                    value: source,
                    selectedBackgroundColor: const Color(0xff29413f),
                    child: _label(source),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SettingsHint(
            message: MaterialLocalizations.of(context).searchFieldLabel,
            child: ShadIconButton(
              width: 42,
              height: 40,
              padding: EdgeInsets.zero,
              cursor: SystemMouseCursors.click,
              hoverBackgroundColor: const Color(0xffadffea),
              pressedBackgroundColor: const Color(0xff5edabb),
              onPressed: controller.search,
              icon:
                  Icon(
                        busy ? LucideIcons.loaderCircle : LucideIcons.search,
                        size: 18,
                      )
                      .animate(target: busy && motion ? 1 : 0)
                      .rotate(end: .5, duration: 250.ms, curve: Curves.easeOut),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String source) => Text(
    source.tr,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
  );
}
