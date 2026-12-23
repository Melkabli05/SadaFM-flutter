/// Local preview words. Authenticated rooms only use the server's visible mask.
abstract final class DemoWordClue {
  static const words = ['banana', 'library', 'umbrella'];

  static String mask(int index, int hints) => words[index]
      .split('')
      .indexed
      .map((entry) => entry.$1 < hints ? entry.$2 : '_')
      .join(' ');
}
