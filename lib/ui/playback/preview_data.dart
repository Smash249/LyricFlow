import 'package:lyric_flow/data/services/lyrics/lyric_parser.dart';

const example = (title: '星河来信', artist: 'LyricFlow', duration: 20.0);
final exampleLines = parseLrc('''
[00:00.00]风把夜色吹成一片海
[00:05.00]有颗星落在我的窗台
[00:10.00]听见城市慢慢安静下来
[00:15.00]等第一束光穿过云彩
''');
