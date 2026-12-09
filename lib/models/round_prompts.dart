/// Randomized prompt phrases inserted into `"<Speaker> says <N> thing(s) <phrase> <Target>"`.
abstract final class RoundPrompts {
  static const String defaultPhrase = 'they like about';

  static const List<String> all = [
    'they like about',
    'they hate about',
    "they'd like to steal from",
    'they admire about',
    'they appreciate about',
    'they envy about',
    'they love about',
    'that remind them of',
  ];
}
