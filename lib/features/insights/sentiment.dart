// Pure Dart: shared by the app and evaluation CLI.
const positiveWords = {
  'happy',
  'joy',
  'great',
  'good',
  'love',
  'excited',
  'relieved',
  'proud',
  'calm',
  'grateful',
  'hopeful',
  'wonderful',
  'fun',
  'enjoyed',
  'better',
  'peaceful',
  'amazing',
  'supported',
  'success',
  'glad',
};
const negativeWords = {
  'sad',
  'bad',
  'angry',
  'hate',
  'anxious',
  'worried',
  'stressed',
  'terrible',
  'awful',
  'lonely',
  'exhausted',
  'overwhelmed',
  'hopeless',
  'upset',
  'lost',
  'failed',
  'scared',
  'frustrated',
  'hurt',
  'miserable',
};
List<String> words(String text) =>
    RegExp(r"[a-z]+(?:'[a-z]+)?")
        .allMatches(text.toLowerCase().replaceAll('’', "'"))
        .map((m) => m.group(0)!)
        .toList();
double baselineScore(String text) {
  var sum = 0, hits = 0, negate = 0;
  for (final word in words(text)) {
    if ({'but', 'however', 'although'}.contains(word)) negate = 0;
    if ({
      'not',
      'never',
      'no',
      "don't",
      "isn't",
      "wasn't",
      "can't",
      "didn't",
    }.contains(word)) {
      negate = 3;
      continue;
    }
    final v = positiveWords.contains(word)
        ? 1
        : negativeWords.contains(word)
        ? -1
        : 0;
    if (v != 0) {
      sum += negate > 0 ? -v : v;
      hits++;
      negate = 0;
    } else if (negate > 0) {
      negate--;
    }
  }
  return hits == 0 ? 0 : sum / hits;
}

String sentimentLabel(double score) => score >= .2
    ? 'positive'
    : score <= -.2
    ? 'negative'
    : 'neutral';
bool riskFlag(String text) {
  final normalized = words(text).join(' ');
  return RegExp(
    r"\b(suicid[a-z]*|kill myself|end my life|want to die|hurt myself|harm myself|self harm|take my own life|don't want to live|do not want to live|better off dead)\b",
  ).hasMatch(normalized);
}
