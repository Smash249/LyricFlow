import 'package:lyric_flow/ui/core/getx_material.dart';
import 'package:lyric_flow/ui/core/themes/app_colors.dart';
import 'package:lyric_flow/ui/core/themes/lyric_style.dart';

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
  });

  final String label;
  final List<String> names;
  final int selected, columns;
  final ValueChanged<int>? onSelect;
  final bool swatches;

  Widget _option(int i) {
    final active = selected == i;
    final accent = swatches ? palettes[i].first : mint;
    return Expanded(
      child: Semantics(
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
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
                    names[i],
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
          width: 48,
          height: names.length > columns ? 41 : 35,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
