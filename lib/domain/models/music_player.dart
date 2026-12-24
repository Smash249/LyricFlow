import 'package:lyric_flow/l10n/zh_cn.dart';

enum MusicPlayer {
  auto('auto', AppText.autoDetect),
  netease('com.netease.163music', AppText.netease),
  qq('com.tencent.QQMusicMac', AppText.qq),
  spotify('com.spotify.client', 'Spotify'),
  apple('com.apple.Music', 'Apple Music');

  const MusicPlayer(this.id, this.label);
  final String id;
  final String label;

  static MusicPlayer fromId(Object? id) =>
      values.firstWhere((p) => p.id == id, orElse: () => auto);
}
