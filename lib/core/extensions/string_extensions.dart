extension StringX on String {
  String get titleCase {
    if (trim().isEmpty) return this;
    return split(' ')
        .where((e) => e.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  bool fuzzyContains(String query) {
    final source = toLowerCase().replaceAll(' ', '');
    final target = query.toLowerCase().replaceAll(' ', '');
    if (source.contains(target)) return true;

    final maxDist = target.length <= 4 ? 1 : 2;
    return _levenshtein(source, target) <= maxDist;
  }

  int _levenshtein(String s, String t) {
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    final rows = s.length + 1;
    final cols = t.length + 1;
    final matrix = List.generate(rows, (_) => List<int>.filled(cols, 0));

    for (var i = 0; i < rows; i++) {
      matrix[i][0] = i;
    }
    for (var j = 0; j < cols; j++) {
      matrix[0][j] = j;
    }

    for (var i = 1; i < rows; i++) {
      for (var j = 1; j < cols; j++) {
        final cost = s[i - 1] == t[j - 1] ? 0 : 1;
        matrix[i][j] = [
          matrix[i - 1][j] + 1,
          matrix[i][j - 1] + 1,
          matrix[i - 1][j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
    }

    return matrix[rows - 1][cols - 1];
  }
}
