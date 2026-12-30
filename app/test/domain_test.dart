import 'package:flutter_test/flutter_test.dart';
import 'package:z_radium/domain/categories.dart';
import 'package:z_radium/models/publication.dart';
import 'package:z_radium/models/settings.dart';

Publication publication(String id, String category, {String? subcategory, bool archived = false}) => Publication(
      id: id,
      name: id,
      url: 'https://$id.org',
      category: category,
      subcategory: subcategory,
      isArchived: archived,
    );

void main() {
  group('categories', () {
    test('small categories fold into Miscellany and closed publications into Time Machine', () {
      final groups = buildCategories([
        for (var i = 0; i < 3; i++) publication('idea$i', 'Ideas & philosophy'),
        publication('lone', 'Arts, design, & architecture'),
        publication('gone', 'Ideas & philosophy', archived: true),
      ]);
      expect(groups.map((group) => group.name), ['Ideas & philosophy', miscellany, timeMachine]);
    });

    test('large categories split by subcategory', () {
      final groups = buildCategories([
        for (var i = 0; i < 12; i++) publication('lit$i', 'Literature & books'),
        for (var i = 0; i < 5; i++) publication('poem$i', 'Literature & books', subcategory: 'Poetry'),
      ]);
      expect(groups.map((group) => group.name), ['Literature & books', 'Poetry']);
      expect(groups.last.publications, hasLength(5));
    });

    test('new publications get a category from their address', () {
      expect(guessCategory('lamjai.in'), 'India & South Asia');
      expect(guessCategory('quantamagazine.org'), 'Science & technology');
    });
  });

  group('date window', () {
    final now = DateTime(2026, 11, 28, 12);

    test('count limit admits everything', () {
      expect(const Settings().admits(DateTime(2001), now), isTrue);
    });

    test('last 24 hours', () {
      const settings = Settings(dailyLimit: DailyLimit.dateRange, dateWindow: DateWindow.past24Hours);
      expect(settings.admits(DateTime(2026, 11, 28, 1), now), isTrue);
      expect(settings.admits(DateTime(2026, 11, 26), now), isFalse);
    });

    test('specific month', () {
      final settings = Settings(
        dailyLimit: DailyLimit.dateRange,
        dateWindow: DateWindow.specificMonth,
        anchorDate: DateTime(2026, 10, 1),
      );
      expect(settings.admits(DateTime(2026, 10, 20), now), isTrue);
      expect(settings.admits(DateTime(2026, 11, 2), now), isFalse);
    });
  });
}
