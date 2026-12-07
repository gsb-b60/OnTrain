import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_filter.dart';

PT _pt({
  String id = 'pt-1',
  String? gender,
  DateTime? dateOfBirth,
  int yearsExperience = 0,
  double? ratingAvg,
}) {
  final createdAt = DateTime(2026, 1, 1);
  return PT(
    id: id,
    headline: 'Headline for $id',
    bio: 'Bio for $id',
    yearsExperience: yearsExperience,
    serviceRadiusKm: 20,
    status: PTStatus.active,
    totalSessionsCompleted: 0,
    autoAcceptBookings: false,
    bookingLeadTimeHours: 2,
    cancellationPolicyHours: 24,
    slug: id,
    createdAt: createdAt,
    updatedAt: createdAt,
    email: '$id@test.com',
    fullName: id,
    isVerified: true,
    gender: gender,
    dateOfBirth: dateOfBirth,
    ratingAvg: ratingAvg,
  );
}

void main() {
  // Fixed "today" so age assertions never drift with the system clock.
  final now = DateTime(2026, 6, 1);

  group('PTExperienceRange', () {
    test('buckets include their boundaries and exclude neighbours', () {
      expect(PTExperienceRange.junior.includes(0), isFalse);
      expect(PTExperienceRange.junior.includes(1), isTrue);
      expect(PTExperienceRange.junior.includes(5), isTrue);
      expect(PTExperienceRange.junior.includes(6), isFalse);

      expect(PTExperienceRange.mid.includes(5), isFalse);
      expect(PTExperienceRange.mid.includes(6), isTrue);
      expect(PTExperienceRange.mid.includes(9), isTrue);
      expect(PTExperienceRange.mid.includes(10), isFalse);

      expect(PTExperienceRange.senior.includes(9), isFalse);
      expect(PTExperienceRange.senior.includes(10), isTrue);
      expect(PTExperienceRange.senior.includes(40), isTrue);
    });
  });

  group('PTFilter.matches', () {
    test('an empty filter matches trainers with unknown profile data', () {
      final filter = const PTFilter();

      expect(filter.isActive, isFalse);
      expect(filter.matches(_pt(), now: now), isTrue);
    });

    test('gender keeps only the selected values', () {
      final male = _pt(id: 'male', gender: PTFilter.genderMale);
      final female = _pt(id: 'female', gender: PTFilter.genderFemale);
      final unknown = _pt(id: 'unknown');

      final onlyFemale = const PTFilter(genders: {PTFilter.genderFemale});
      expect(onlyFemale.matches(male, now: now), isFalse);
      expect(onlyFemale.matches(female, now: now), isTrue);
      expect(onlyFemale.matches(unknown, now: now), isFalse);

      final both = const PTFilter(
        genders: {PTFilter.genderMale, PTFilter.genderFemale},
      );
      expect(both.matches(male, now: now), isTrue);
      expect(both.matches(female, now: now), isTrue);
      expect(both.matches(unknown, now: now), isFalse);
    });

    test('experience ranges are OR-ed', () {
      final filter = const PTFilter(
        experienceRanges: {PTExperienceRange.junior, PTExperienceRange.senior},
      );

      expect(filter.matches(_pt(yearsExperience: 3), now: now), isTrue);
      expect(filter.matches(_pt(yearsExperience: 12), now: now), isTrue);
      expect(filter.matches(_pt(yearsExperience: 7), now: now), isFalse);
    });

    test('age bounds are inclusive and exclude unknown birth dates', () {
      final filter = const PTFilter(minAge: 25, maxAge: 35);

      expect(
        filter.matches(
          _pt(dateOfBirth: DateTime(1991, 6, 1)), // exactly 35
          now: now,
        ),
        isTrue,
      );
      expect(
        filter.matches(
          _pt(dateOfBirth: DateTime(2001, 6, 1)), // exactly 25
          now: now,
        ),
        isTrue,
      );
      expect(
        filter.matches(
          _pt(dateOfBirth: DateTime(2002, 6, 1)), // 24
          now: now,
        ),
        isFalse,
      );
      expect(
        filter.matches(
          _pt(dateOfBirth: DateTime(1990, 6, 1)), // 36
          now: now,
        ),
        isFalse,
      );
      expect(filter.matches(_pt(), now: now), isFalse);
    });

    test(
      'age is computed in whole years and handles a birthday not reached',
      () {
        // 35 years and 364 days: still 35.
        expect(_pt(dateOfBirth: DateTime(1990, 6, 2)).ageAt(now), 35);
        // Birthday today: 36.
        expect(_pt(dateOfBirth: DateTime(1990, 6, 1)).ageAt(now), 36);
        expect(_pt().ageAt(now), isNull);
      },
    );

    test('top rated requires 4.5 stars and excludes unrated trainers', () {
      const filter = PTFilter(topRatedOnly: true);

      expect(filter.matches(_pt(ratingAvg: 4.5), now: now), isTrue);
      expect(filter.matches(_pt(ratingAvg: 4.9), now: now), isTrue);
      expect(filter.matches(_pt(ratingAvg: 4.49), now: now), isFalse);
      expect(filter.matches(_pt(), now: now), isFalse);
    });

    test('categories combine with AND', () {
      const filter = PTFilter(
        genders: {PTFilter.genderFemale},
        experienceRanges: {PTExperienceRange.senior},
        minAge: 30,
        maxAge: 40,
        topRatedOnly: true,
      );

      final match = _pt(
        gender: PTFilter.genderFemale,
        yearsExperience: 12,
        dateOfBirth: DateTime(1990, 1, 1),
        ratingAvg: 4.8,
      );
      expect(filter.matches(match, now: now), isTrue);

      expect(
        filter.matches(
          _pt(
            gender: PTFilter.genderFemale,
            yearsExperience: 12,
            dateOfBirth: DateTime(1990, 1, 1),
            ratingAvg: 4.0,
          ),
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('PTFilter metadata', () {
    test('isActive tracks every category', () {
      expect(const PTFilter(genders: {'male'}).isActive, isTrue);
      expect(
        const PTFilter(experienceRanges: {PTExperienceRange.junior}).isActive,
        isTrue,
      );
      expect(const PTFilter(minAge: 20).isActive, isTrue);
      expect(const PTFilter(maxAge: 40).isActive, isTrue);
      expect(const PTFilter(topRatedOnly: true).isActive, isTrue);
    });

    test('summary describes the active categories', () {
      const filter = PTFilter(
        genders: {PTFilter.genderMale},
        experienceRanges: {PTExperienceRange.junior},
        minAge: 20,
        maxAge: 35,
        topRatedOnly: true,
      );

      expect(filter.summary, 'Male · 1-5 years · 20-35 yrs · Top rated');

      expect(
        const PTFilter(
          experienceRanges: {
            PTExperienceRange.senior,
            PTExperienceRange.mid,
          },
        ).summary,
        '6-9 years, 10+ years',
      );
    });

    test('copyWith replaces only the provided values', () {
      const original = PTFilter(
        genders: {PTFilter.genderMale},
        minAge: 20,
        maxAge: 35,
      );

      final updated = original.copyWith(
        genders: {PTFilter.genderFemale},
        clearAge: true,
      );

      expect(updated.genders, {PTFilter.genderFemale});
      expect(updated.minAge, isNull);
      expect(updated.maxAge, isNull);
      expect(original.minAge, 20);
    });

    test('equality is value based', () {
      expect(
        const PTFilter(
          genders: {PTFilter.genderMale},
          experienceRanges: {PTExperienceRange.senior},
        ),
        const PTFilter(
          experienceRanges: {PTExperienceRange.senior},
          genders: {PTFilter.genderMale},
        ),
      );
      expect(
        const PTFilter(genders: {PTFilter.genderMale}),
        isNot(const PTFilter(genders: {PTFilter.genderFemale})),
      );
    });
  });
}
