import 'dart:io';

import 'package:flutter_test/flutter_test.dart' hide matches;
import 'package:lyric_flow/app/core/lyrics/lyric_parser.dart';
import 'package:lyric_flow/app/core/lyrics/matching.dart';
import 'package:lyric_flow/app/core/lyrics/timing.dart';
import 'package:lyric_flow/app/data/codecs/qrc.dart';
import 'package:lyric_flow/app/data/models/lyrics.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/playback/widgets/flow_line.dart';

void main() {
  const song = (title: '晚风', artist: '流光', duration: 210.0);
  test('Repeated timestamps, offsets, bilingual lines and fractions', () {
    final lines = parseLrc('''
[ti:标题]
[00:01.2][01:02.345]重复
[00:00.90]第一句
[00:01.20]翻译
[offset:+100]
[00:05] 
[99:88.5]错误
''');
    expect(lines.map((e) => e.ms), [800, 1100, 62245]);
    expect(lines[1].translation, '翻译');
    expect(lines.last.text, '重复');
    expect(lineAt(lines, 799), -1);
    expect(lineAt(lines, 1100), 1);
    expect(lineAt(lines, 999999), 2);
    expect(lineAt(lines, 830), 0);
    expect(lineAt([], 1), -1);
  });

  test('Flow starts on the line and follows word or line timing', () {
    const line = (ms: 1000, text: '这一路上走走停停', translation: '', words: <Word>[]);
    const next = (ms: 5000, text: '下一句', translation: '', words: <Word>[]);
    expect(flowSpan(line, next), 4000);
    expect(flowProgress(1000, line, next), 0);
    expect(flowProgress(1000 + flowSpan(line, next), line, next), 1);
    expect(flowProgress(999, line, next), 0);
    expect(flowProgress(3000, line, next), closeTo(0.5, 0.02));

    const sung = (
      ms: 1040,
      text: '阳光下的泡沫是彩色的',
      translation: '',
      words: <Word>[
        (ms: 1040, end: 1790, text: '阳'),
        (ms: 1790, end: 2070, text: '光'),
        (ms: 2070, end: 2680, text: '下'),
        (ms: 2680, end: 2950, text: '的'),
        (ms: 2950, end: 3350, text: '泡'),
        (ms: 3350, end: 4610, text: '沫'),
        (ms: 4610, end: 5180, text: '是'),
        (ms: 5180, end: 5480, text: '彩'),
        (ms: 5480, end: 6400, text: '色'),
        (ms: 6400, end: 6880, text: '的'),
      ],
    );
    expect(flowSpan(sung, null), 5840);
    expect(flowProgress(1040, sung, null), 0);
    expect(flowProgress(3350, sung, null), closeTo(0.5, 0.001));
    expect(flowProgress(3980, sung, null), closeTo(0.55, 0.02));
    expect(flowProgress(6880, sung, null), 1);
  });

  test('Keeps karaoke word times and estimates them when absent', () {
    final yrc = parseLrc('''
[13010,4780](13010,660,0)从(13670,670,0)不(14340,30,0) (14370,480,0)主(14850,610,0)动(15460,30,0) (15490,330,0)示(15820,1070,0)弱
[00:13.010]Never show weakness
''');
    expect(yrc.single.text, '从不 主动 示弱');
    expect(yrc.single.translation, 'Never show weakness');
    expect(yrc.single.words.map((w) => w.text), ['从', '不', '主', '动', '示', '弱']);
    expect(wordAt(yrc.single.words, 13010), 0);
    expect(wordAt(yrc.single.words, 13670), 1);

    final enhanced = parseLrc('[00:12.00]<00:12.00>风<00:12.40>把夜色吹来');
    expect(enhanced.single.words.map((w) => w.text), ['风', '把夜色吹来']);
    expect(enhanced.single.words.first.ms, 12000);
    expect(timedWords(enhanced.single, null, 900).map((w) => w.text), [
      '风',
      '把',
      '夜',
      '色',
      '吹',
      '来',
    ]);

    const line = (ms: 1000, text: '这一路', translation: '', words: <Word>[]);
    final estimated = timedWords(line, null, 900);
    expect(estimated.map((w) => w.text), ['这', '一', '路']);
    expect(wordAt(estimated, 1000), 0);
    expect(lyricTokens('Hello 世界'), ['Hello', ' ', '世', '界']);
  });

  test('QRC quotes in credits and lyrics do not truncate the timeline', () {
    final lines = parseLrc('''
<Lyric_1 LyricType="1" LyricContent="[0,36]Title - Artist(0,36)
[36,433]词：(36,18)A "B" C(54,415)
[1000,500]Say "hi"(1000,500)
[57430,1373]Later(57430,1373)
[58803,2846]Next(58803,2846)
"/>
''');
    expect(lines.map((line) => line.text), [
      'Title - Artist',
      'Say "hi"',
      'Later',
      'Next',
    ]);
    final current = lines[lineAt(lines, 58000)];
    expect(current.text, 'Later');
    expect(current.words.single.end, 58803);
  });

  test('Parses QRC, KRC and TTML word timings', () {
    final qrc = parseLrc('''
[ti:测试]
[0,315]词：(0,45)测试(45,90)
[1040,800]阳(1040,280)光(1320,520)
[00:01.04]Sunshine
''');
    expect(qrc.single.text, '阳光');
    expect(qrc.single.translation, 'Sunshine');
    expect(qrc.single.words.map((w) => w.text), ['阳', '光']);
    expect(qrc.single.words.first.ms, 1040);
    expect(qrc.single.words.last.end, 1840);

    final krc = parseLrc('[1040,800]<0,280,0>阳<280,520,0>光');
    expect(krc.single.words.map((w) => '${w.text}:${w.ms}-${w.end}'), [
      '阳:1040-1320',
      '光:1320-1840',
    ]);

    final ttml = parseLrc('''
<tt><body><p begin="00:01.040" end="00:01.840"><span begin="00:01.040" end="00:01.320">阳</span><span begin="00:01.320" end="00:01.840">光</span><span ttm:role="x-translation">Sunshine</span><span ttm:role="x-roman">you kou</span></p></body></tt>
''');
    expect(ttml.single.text, '阳光');
    expect(ttml.single.translation, 'Sunshine');
    expect(ttml.single.words.map((w) => w.text), ['阳', '光']);
    expect(ttml.single.words.last.end, 1840);

    expect(
      decryptQrc(
        'a6e1fae6aa764c4a1d6b20f8dfa5c8ff43a5f8246c0c9d5ac79ac527329e4c900b79621d37e817e4',
      ),
      '[0,900]测(0,400)试(400,500)\n',
    );
  });

  test('Rejects a different artist and another cut of the same song', () {
    expect(matches(song, '晚 风', '流光', 209), isTrue);
    expect(matches(song, '晚风', '其他歌手', 209), isFalse);
    expect(matches(song, '晚风', '流光', 230), isFalse);
  });

  test('Offline cache, imported override and track isolation', () async {
    final dir = await Directory.systemTemp.createTemp('lyricflow-test');
    addTearDown(() => dir.delete(recursive: true));
    final store = LyricsRepository(directory: dir);
    await store.save(song, '[00:00.00]缓存', imported: false);
    expect((await store.load(song, online: false)).lines.single.text, '缓存');
    await store.save(song, '[00:01.00]本地');
    expect((await store.load(song, online: false)).lines.single.text, '本地');
    expect(
      (await store.load((
        title: '别的歌',
        artist: '流光',
        duration: 210.0,
      ), online: false)).lines,
      isEmpty,
    );
  });
}
