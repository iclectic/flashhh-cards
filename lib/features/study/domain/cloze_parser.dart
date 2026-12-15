/// Anki-style cloze markup helpers: `The {{c1::capital}} of France`.
abstract final class ClozeParser {
  static final RegExp _pattern = RegExp(r'\{\{c(\d+)::([^}]+)\}\}');

  static bool hasMarkup(String question) => _pattern.hasMatch(question);

  /// Prompt shown before reveal, with deletions blanked.
  static String prompt(String question) {
    return question.replaceAllMapped(_pattern, (_) => '[…]');
  }

  /// Full sentence with cloze text restored (no markup).
  static String revealed(String question) {
    return question.replaceAllMapped(_pattern, (match) => match.group(2) ?? '');
  }

  /// Expected typed answers joined with "; " in markup order.
  static String expectedAnswer(String question) {
    return _pattern
        .allMatches(question)
        .map((match) => (match.group(2) ?? '').trim())
        .where((part) => part.isNotEmpty)
        .join('; ');
  }

  /// Number of `{{cN::…}}` deletions in [question].
  static int deletionCount(String question) =>
      _pattern.allMatches(question).length;

  /// The question split into plain text and deletions, in order, so the
  /// study card can style blanks and revealed answers.
  static List<ClozeSegment> segments(String question) {
    final result = <ClozeSegment>[];
    var cursor = 0;
    for (final match in _pattern.allMatches(question)) {
      if (match.start > cursor) {
        result.add(ClozeSegment(question.substring(cursor, match.start)));
      }
      result.add(ClozeSegment(match.group(2) ?? '', isDeletion: true));
      cursor = match.end;
    }
    if (cursor < question.length) {
      result.add(ClozeSegment(question.substring(cursor)));
    }
    return result;
  }
}

final class ClozeSegment {
  const ClozeSegment(this.text, {this.isDeletion = false});

  final String text;
  final bool isDeletion;
}
