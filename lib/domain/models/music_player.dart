enum MusicPlayer {
  auto('auto', '自动识别'),
  netease('com.netease.163music', '网易云音乐'),
  qq('com.tencent.QQMusicMac', 'QQ 音乐'),
  spotify('com.spotify.client', 'Spotify'),
  apple('com.apple.Music', 'Apple Music');

  const MusicPlayer(this.id, this.label);
  final String id;
  final String label;

  static MusicPlayer fromId(Object? id) =>
      values.firstWhere((p) => p.id == id, orElse: () => auto);
}
