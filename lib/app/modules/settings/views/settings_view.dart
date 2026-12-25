import 'package:lyric_flow/app/core/getx_material.dart';
import 'package:lyric_flow/app/core/platform/platform_bridge.dart';
import 'package:lyric_flow/app/core/themes/component_theme.dart';
import 'package:lyric_flow/app/data/providers/lyrics/lyrics_source.dart';
import 'package:lyric_flow/app/modules/lyrics_search/services/sidebar_search_cache.dart';
import 'package:lyric_flow/app/modules/lyrics_search/views/lyrics_search_view.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_controls.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_footer.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_header.dart';
import 'package:lyric_flow/app/modules/settings/widgets/settings_preview.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SettingsView extends StatefulWidget {
  const SettingsView(this.s, {super.key, this.sources});
  final PlaybackController s;
  final List<LyricsSource>? sources;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: ComponentTheme.motion,
  );
  late final _progress = _animation.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );
  late final _offset = _progress.drive(
    Tween(begin: const Offset(.12, 0), end: Offset.zero),
  );

  @override
  void dispose() {
    _searchCache.clear();
    _animation.dispose();
    super.dispose();
  }

  final _searchCache = SidebarSearchCache();
  static const _extension = 300.0;
  bool _expanded = false;
  PlaybackController get s => widget.s;

  void _toggleSearch() {
    if (_expanded) {
      _closeSearch();
      return;
    }
    final reopening = !_animation.isDismissed;
    setState(() => _expanded = true);
    if (!reopening) bridge.invokeMethod<void>('searchWidth', _extension);
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 1;
    } else {
      _animation.forward();
    }
  }

  Future<void> _closeSearch() async {
    if (!_expanded) return;
    setState(() => _expanded = false);
    // Keep the native window wide until the sidebar has slid out.
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.reset();
    } else {
      await _animation.reverse();
    }
    if (!mounted || _expanded) return;
    setState(() {});
    bridge.invokeMethod<void>('searchWidth', 0.0);
  }

  @override
  void didUpdateWidget(SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _searchCache.retain(s.track, s.album);
    if (s.track == null && (_expanded || !_animation.isDismissed)) {
      _animation.reset();
      _expanded = false;
      bridge.invokeMethod<void>('searchWidth', 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final track = s.track;
    return ShadTheme(
      data: ComponentTheme.dark,
      child: ShadToaster(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final width = (bounds.maxWidth - 756).clamp(256.0, _extension);
            return Material(
              color: const Color(0xff17181c),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(21),
                side: const BorderSide(color: Colors.white12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (track != null && (_expanded || !_animation.isDismissed))
                    SizedBox(
                      width: width,
                      child: ClipRect(
                        child: IgnorePointer(
                          ignoring: !_expanded,
                          child: FadeTransition(
                            opacity: _progress,
                            child: SlideTransition(
                              position: _offset,
                              child: LyricsSearchView(
                                s,
                                track,
                                key: ValueKey((track, s.album)),
                                cache: _searchCache,
                                sources: widget.sources,
                                onClose: _closeSearch,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(child: _body()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _body() => LayoutBuilder(
    key: const ValueKey('settingsBody'),
    builder: (context, bounds) {
      final roomy = bounds.maxHeight >= 670;
      return Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: bounds.maxWidth.clamp(756.0, 1000.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  SettingsHeader(s),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: roomy ? 164 : 150,
                            ),
                            child: SettingsPreview(s),
                          ),
                          SizedBox(height: roomy ? 12 : 10),
                          SettingsControls(s),
                        ],
                      ),
                    ),
                  ),
                  ShadSeparator.horizontal(
                    margin: EdgeInsets.symmetric(vertical: roomy ? 7 : 5),
                  ),
                  SettingsFooter(
                    s,
                    onCover: _toggleSearch,
                    searchOpen: _expanded,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
