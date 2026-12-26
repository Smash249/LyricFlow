import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/themes/app_colors.dart';
import 'package:lyric_flow/app/core/themes/lyric_style.dart';
import 'package:lyric_flow/app/core/widgets/settings_hint.dart';
import 'package:lyric_flow/app/modules/settings/widgets/effect_icon.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_spacing.dart';
import 'package:lyric_flow/l10n/app_translations.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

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

  static const _height = 29.0;
  static const _gap = 6.5;

  // The last row can contain fewer options, so its cells can be wider.
  Widget _grid(BuildContext context, BoxConstraints bounds) {
    final row = selected ~/ columns;
    final count = (names.length - row * columns).clamp(1, columns);
    final width = bounds.maxWidth / count;
    final accent = swatches ? palettes[selected].first : mint;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : 220.ms;
    return Stack(
      children: [
        AnimatedPositioned(
          key: ValueKey('selection-$label'),
          duration: duration,
          curve: Curves.easeOutCubic,
          left: (selected % columns) * width,
          top: row * (_height + _gap),
          height: _height,
          width: width,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              color: accent.withAlpha(36),
              border: Border.all(color: accent.withAlpha(30), width: .7),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        Column(
          children: [
            for (var start = 0; start < names.length; start += columns) ...[
              if (start > 0)
                const SizedBox(
                  height: _gap,
                  child: Center(
                    child: ShadSeparator.horizontal(
                      thickness: .5,
                      margin: EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ),
              SizedBox(
                height: _height,
                child: Row(
                  children: [
                    for (
                      var i = start;
                      i < start + columns && i < names.length;
                      i++
                    )
                      _option(i),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _option(int i) {
    final active = selected == i;
    final accent = swatches ? palettes[i].first : mint;
    final info = hint?.call(i);
    final option = LayoutBuilder(
      builder: (context, bounds) => ShadToggle(
        value: active,
        enabled: onSelect != null,
        onChanged: (_) => onSelect?.call(i),
        height: _height,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        selectedBackgroundColor: Colors.transparent,
        selectedHoverBackgroundColor: accent.withAlpha(18),
        hoverBackgroundColor: Colors.white.withAlpha(19),
        child: AnimatedScale(
          scale: active ? 1.035 : .98,
          curve: Curves.easeOutBack,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : 150.ms,
          child: SizedBox(
            width: bounds.maxWidth - 8,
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
                    SizedBox(width: columns == 5 ? 3 : 6),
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
    );
    return Expanded(
      child: info == null
          ? option
          : SettingsHint(message: info.$2.tr, child: option),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : 160.ms,
    opacity: onSelect == null ? .38 : 1,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: Localizations.localeOf(context).languageCode == 'zh' ? 48 : 68,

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
          child: ShadCard(
            padding: EdgeInsets.symmetric(
              horizontal: 3,
              vertical:
                  (names.length > columns ? 5 : 3) +
                  SettingsSpacing.cardInset(context),
            ),
            backgroundColor: const Color(0xff25272d),
            border: ShadBorder.none,
            shadows: const [],
            child: LayoutBuilder(builder: _grid),
          ),
        ),
      ],
    ),
  );
}
