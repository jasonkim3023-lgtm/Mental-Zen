import '../../models/checkin.dart';

class TagEffect {
  const TagEffect(this.tag, this.difference, this.withCount, this.withoutCount);
  final String tag;
  final double difference;
  final int withCount, withoutCount;
}

double mean(Iterable<int> values) =>
    values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;
List<TagEffect> tagEffects(List<Checkin> days) {
  if (days.length < 4) return [];
  final result = <TagEffect>[];
  for (final tag in days.expand((d) => d.tags).toSet()) {
    final withTag = days
        .where((d) => d.tags.contains(tag))
        .map((d) => d.mood)
        .toList();
    final without = days
        .where((d) => !d.tags.contains(tag))
        .map((d) => d.mood)
        .toList();
    if (withTag.length < 2 || without.length < 2) continue;
    final diff = mean(withTag) - mean(without);
    if (diff.abs() >= .2)
      result.add(TagEffect(tag, diff, withTag.length, without.length));
  }
  return result..sort((a, b) {
    final c = b.difference.compareTo(a.difference);
    return c == 0 ? a.tag.compareTo(b.tag) : c;
  });
}
