import 'package:flutter_test/flutter_test.dart';
import 'package:life_shuffle/models/activity.dart';
import 'package:life_shuffle/services/starter_activity_library.dart';

void main() {
  group('StarterActivityLibrary', () {
    test('has a substantial catalogue within the existing category model', () {
      final groupCategories =
          StarterActivityLibrary.groups.map((group) => group.category).toList();

      expect(groupCategories, Activity.categories);

      final activities = StarterActivityLibrary.groups
          .expand((group) => group.activities)
          .toList();
      expect(activities.length, greaterThanOrEqualTo(79));
    });

    test('contains only valid, deduplicated starter activity data', () {
      final ids = <String>{};
      final titles = <String>{};

      for (final group in StarterActivityLibrary.groups) {
        expect(Activity.categories, contains(group.category));
        expect(group.activities, isNotEmpty);

        for (final activity in group.activities) {
          expect(activity.id, startsWith('starter_'));
          expect(ids.add(activity.id), isTrue, reason: activity.id);

          final normalizedTitle = activity.title.trim().toLowerCase();
          expect(normalizedTitle, isNotEmpty);
          expect(titles.add(normalizedTitle), isTrue, reason: activity.title);

          expect(activity.category, group.category);
          expect(Activity.categories, contains(activity.category));
          expect(Activity.preferredTimes, contains(activity.preferredTime));
          expect(activity.durationMinutes, greaterThan(0));
          expect(activity.maxPerWeek, inInclusiveRange(1, 7));
          expect(activity.allowedWeekdays, isNotEmpty);
          expect(activity.allowedWeekdays.length,
              greaterThanOrEqualTo(activity.maxPerWeek));
          expect(activity.allowedWeekdays.toSet(),
              hasLength(activity.allowedWeekdays.length));

          for (final weekday in activity.allowedWeekdays) {
            expect(weekday, inInclusiveRange(1, 7));
          }
        }
      }
    });
  });
}
