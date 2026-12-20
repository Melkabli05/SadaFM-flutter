/// A single contiguous span in a word-level correction diff.
class CorrectionDiffPart {
  const CorrectionDiffPart({required this.text, required this.changed});

  final String text;
  final bool changed;

  @override
  bool operator ==(Object other) =>
      other is CorrectionDiffPart &&
      other.text == text &&
      other.changed == changed;

  @override
  int get hashCode => Object.hash(text, changed);
}

class CorrectionDiffResult {
  const CorrectionDiffResult({
    required this.originalParts,
    required this.correctedParts,
  });

  final List<CorrectionDiffPart> originalParts;
  final List<CorrectionDiffPart> correctedParts;
}

/// Unicode-aware word/whitespace/punctuation tokenizer for Latin, French, and Arabic.
final _tokenPattern = RegExp(r'\s+|[\p{L}\p{N}\p{M}]+|[^\s\p{L}\p{N}\p{M}]+', unicode: true);

List<String> _segmentWords(String input) =>
    _tokenPattern.allMatches(input).map((m) => m.group(0)!).toList();

List<CorrectionDiffPart> _mergeAdjacent(List<CorrectionDiffPart> parts) {
  final merged = <CorrectionDiffPart>[];
  for (final part in parts) {
    if (part.text.isEmpty) continue;
    if (merged.isNotEmpty && merged.last.changed == part.changed) {
      merged[merged.length - 1] = CorrectionDiffPart(
        text: '${merged.last.text}${part.text}',
        changed: part.changed,
      );
    } else {
      merged.add(part);
    }
  }
  return merged;
}

/// Computes an LCS word-level diff mirroring Angular web's `computeCorrectionDiff`.
CorrectionDiffResult computeCorrectionDiff(String original, String corrected) {
  final origTokens = _segmentWords(original);
  final corrTokens = _segmentWords(corrected);
  final m = origTokens.length;
  final n = corrTokens.length;

  final dp = List<List<int>>.generate(
    m + 1,
    (_) => List<int>.filled(n + 1, 0),
  );
  for (var i = m - 1; i >= 0; i--) {
    for (var j = n - 1; j >= 0; j--) {
      dp[i][j] = origTokens[i] == corrTokens[j]
          ? dp[i + 1][j + 1] + 1
          : (dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
    }
  }

  final origParts = <CorrectionDiffPart>[];
  final corrParts = <CorrectionDiffPart>[];
  var i = 0;
  var j = 0;
  while (i < m && j < n) {
    if (origTokens[i] == corrTokens[j]) {
      origParts.add(CorrectionDiffPart(text: origTokens[i], changed: false));
      corrParts.add(CorrectionDiffPart(text: corrTokens[j], changed: false));
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      origParts.add(CorrectionDiffPart(text: origTokens[i], changed: true));
      i++;
    } else {
      corrParts.add(CorrectionDiffPart(text: corrTokens[j], changed: true));
      j++;
    }
  }
  while (i < m) {
    origParts.add(CorrectionDiffPart(text: origTokens[i++], changed: true));
  }
  while (j < n) {
    corrParts.add(CorrectionDiffPart(text: corrTokens[j++], changed: true));
  }

  return CorrectionDiffResult(
    originalParts: _mergeAdjacent(origParts),
    correctedParts: _mergeAdjacent(corrParts),
  );
}
