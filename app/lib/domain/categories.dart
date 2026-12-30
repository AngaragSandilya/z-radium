import '../models/publication.dart';

/// Top-level subject categories, in display order.
const categoryOrder = [
  'Ideas & philosophy',
  'Science & technology',
  'Nature & environment',
  'History & archives',
  'Literature & books',
  'Arts, design, & architecture',
  'Society & narrative',
  'Politics & economics',
  'India & South Asia',
  'Deep watches',
  miscellany,
  timeMachine,
];

const miscellany = 'Miscellany';
const timeMachine = 'Time Machine';

/// A category above this size is split by subcategory.
const _splitAbove = 15;

/// A subcategory needs at least this many publications to stand alone.
const _subcategoryMinimum = 4;

/// A category below this size is folded into [miscellany].
const _mergeBelow = 3;

class CategoryGroup {
  const CategoryGroup(this.name, this.publications);

  final String name;
  final List<Publication> publications;
}

/// Rebuilds the category list from the current publications.
///
/// Runs whenever a publication is added, edited, or removed, so the
/// grouping stays balanced as the list grows.
List<CategoryGroup> buildCategories(List<Publication> publications) {
  final groups = <String, List<Publication>>{};
  void add(String name, Publication publication) => (groups[name] ??= []).add(publication);

  final byParent = <String, List<Publication>>{};
  for (final publication in publications) {
    if (publication.isArchived) {
      add(timeMachine, publication);
    } else {
      (byParent[publication.category] ??= []).add(publication);
    }
  }

  for (final MapEntry(key: parent, value: members) in byParent.entries) {
    if (members.length < _mergeBelow) {
      for (final publication in members) {
        add(miscellany, publication);
      }
      continue;
    }
    if (members.length <= _splitAbove) {
      for (final publication in members) {
        add(parent, publication);
      }
      continue;
    }
    final bySubcategory = <String, List<Publication>>{};
    for (final publication in members) {
      final key = publication.subcategory;
      if (key != null) (bySubcategory[key] ??= []).add(publication);
    }
    for (final publication in members) {
      final key = publication.subcategory;
      final standsAlone = key != null && bySubcategory[key]!.length >= _subcategoryMinimum;
      add(standsAlone ? key : parent, publication);
    }
  }

  int rank(String name) {
    final index = categoryOrder.indexOf(name);
    if (index != -1) return index * 100;
    final parent = publications.firstWhere(
      (publication) => publication.subcategory == name,
      orElse: () => publications.first,
    );
    final parentIndex = categoryOrder.indexOf(parent.category);
    return (parentIndex == -1 ? categoryOrder.indexOf(miscellany) : parentIndex) * 100 + 1;
  }

  final names = groups.keys.toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  return [for (final name in names) CategoryGroup(name, groups[name]!)];
}

/// Guesses a category for a newly added publication from its name and address.
String guessCategory(String text) {
  const rules = <(String, String)>[
    (r'film|video|doc|cinema|youtube|vimeo', 'Deep watches'),
    (r'india|desh|south ?asia|assam|bengal|kerala|delhi|mumbai|nepal|lanka|pakistan|bangladesh|\.in\b', 'India & South Asia'),
    (r'science|quanta|nautilus|physics|math|tech|code|engineer', 'Science & technology'),
    (r'nature|climate|earth|ocean|wild|ecolog|environment', 'Nature & environment'),
    (r'history|archive|past|heritage', 'History & archives'),
    (r'book|review|literary|poetry|fiction|letters|\blit\b', 'Literature & books'),
    (r'\bart|design|architect|photo', 'Arts, design, & architecture'),
    (r'politic|policy|econom|affairs|foreign', 'Politics & economics'),
    (r'philosoph|ideas|psych|mind|essay', 'Ideas & philosophy'),
  ];
  final lower = text.toLowerCase();
  for (final (pattern, category) in rules) {
    if (RegExp(pattern).hasMatch(lower)) return category;
  }
  return 'Society & narrative';
}
