import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/user_avatar.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('male gender shows the male default avatar', (tester) async {
    await tester.pumpWidget(
      _wrap(const UserAvatar(radius: 32, gender: 'male')),
    );

    expect(find.byIcon(Icons.man_rounded), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, AppColors.avatarMaleBackground);
  });

  testWidgets('female gender shows the female default avatar', (tester) async {
    await tester.pumpWidget(
      _wrap(const UserAvatar(radius: 32, gender: 'female')),
    );

    expect(find.byIcon(Icons.woman_rounded), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, AppColors.avatarFemaleBackground);
  });

  testWidgets('missing or other gender falls back to the neutral avatar', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const UserAvatar(radius: 32)));

    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, AppColors.greyAqua);
  });

  testWidgets('a blank URL still uses the gender default', (tester) async {
    await tester.pumpWidget(
      _wrap(const UserAvatar(radius: 32, avatarUrl: '   ', gender: 'female')),
    );

    expect(find.byIcon(Icons.woman_rounded), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a saved URL renders a network image and falls back on error', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const UserAvatar(
          radius: 32,
          avatarUrl: 'https://example.invalid/avatar.jpg',
          gender: 'male',
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    await tester.pumpAndSettle();
    // Widget tests reject HTTP images, so the error fallback takes over.
    expect(find.byIcon(Icons.man_rounded), findsOneWidget);
  });
}
