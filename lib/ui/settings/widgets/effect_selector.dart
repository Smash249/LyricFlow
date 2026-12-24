import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';
import 'package:lyric_flow/ui/settings/widgets/effect_icon.dart';

/// One continuous surface per setting, including presets that span several rows.
class EffectSelector extends StatelessWidget {
  const EffectSelector({
    super.key,
    required this.label,
    required this.names,
    required this.selected,
    required this.onSelect,
    required this.columns,
    this.swatches = false,
    this.leading,
    this.hint,
    this.colors = const [],
  }) : assert(hint == null || colors.length >= 2);

  final String label;
  final List<String> names;
  final int selected, columns;
  final ValueChanged<int>? onSelect;
  final bool swatches;
  final EffectHint Function(int index)? hint;
  final List<Color> colors;
  final Widget Function(int index)? leading;

  Widget _option(int i) {
    final active = selected == i;
    final accent = swatches ? palettes[i].first : mint;
    final info = hint?.call(i);
    final option = Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? accent.withAlpha(36) : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: onSelect == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          hoverColor: Colors.white.withAlpha(19),
          onTap: onSelect == null ? null : () => onSelect!(i),
          child: SizedBox(
            height: 29,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (info != null) ...[
                      EffectIcon(info.$1, colors),
                      SizedBox(width: columns == 5 ? 3 : 6),
                    ],
                    if (leading != null) ...[
                      leading!(i),
                      const SizedBox(width: 6),
                    ],
                    if (swatches) ...[
                      Container(
                        height: 13,
                        width: 13,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: palettes[i],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      names[i].tr,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? accent : const Color(0xffd1d4da),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Expanded(
      child: info == null
          ? option
          : Tooltip(
              message: info.$2.tr,
              waitDuration: const Duration(milliseconds: 450),
              child: option,
            ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: const Duration(milliseconds: 160),
    opacity: onSelect == null ? .38 : 1,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: Localizations.localeOf(context).languageCode == 'zh' ? 48 : 68,
          height: names.length > columns ? 41 : 35,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 3,
              vertical: names.length > columns ? 6 : 3,
            ),
            decoration: BoxDecoration(
              color: const Color(0xff25272d),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                for (var start = 0; start < names.length; start += columns) ...[
                  if (start > 0)
                    const Divider(
                      height: 7,
                      thickness: .5,
                      indent: 8,
                      endIndent: 8,
                      color: Colors.white10,
                    ),
                  Row(
                    children: [
                      for (
                        var i = start;
                        i < start + columns && i < names.length;
                        i++
                      )
                        _option(i),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
