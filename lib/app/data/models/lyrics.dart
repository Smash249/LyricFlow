typedef Track = ({String title, String artist, double duration});
typedef Word = ({int ms, int end, String text});
typedef Line = ({int ms, String text, String translation, List<Word> words});
typedef Sheet = ({List<Line> lines, String source});
