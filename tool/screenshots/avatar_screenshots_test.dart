// Captures the profile screen and edit form with a saved profile picture.
// Run manually from the repository root:
//
//   flutter test tool/screenshots/avatar_screenshots_test.dart
//
// This file lives outside test/ on purpose: it needs the Flutter SDK's Roboto
// and MaterialIcons fonts to produce readable screenshots.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  UserData user;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);
}

UserData _user(String avatarUrl) {
  return UserData(
    id: 'client-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    phone: '+84 912 345 678',
    dateOfBirth: DateTime(1995, 4, 12),
    gender: 'male',
    avatarUrl: avatarUrl,
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    throw StateError('FLUTTER_ROOT is not set; run with `flutter test`.');
  }
  final fontsDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(
          File('${fontsDir.path}/$file').readAsBytesSync().buffer.asByteData(),
        ),
      );
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

Future<void> _pump(WidgetTester tester, AuthController auth) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            fontFamily: 'Roboto',
            primaryColor: AppColors.aquaTeal,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.grey),
          ),
          home: const ProfilePage(isMainScreen: true),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String fileName) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$fileName')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this.bytes);

  final List<int> bytes;

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _FakeHttpClientRequest(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this.bytes);

  final List<int> bytes;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this.bytes);

  final List<int> bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('captures profile and edit screens with a saved avatar', (
    tester,
  ) async {
    const avatarUrl =
        'https://example.supabase.co/storage/v1/object/public/avatars/client-1/avatar.png';
    final avatarBytes = File(
      'tool/screenshots/fixtures/sample_avatar.png',
    ).readAsBytesSync();
    debugNetworkImageHttpClientProvider = () => _FakeHttpClient(avatarBytes);
    try {
      final auth = AuthController(repo: _FakeAuthrepo(_user(avatarUrl)));
      await auth.getCurrentUserData();
      await _pump(tester, auth);

      await tester.runAsync(() async {
        await precacheImage(
          NetworkImage(avatarUrl),
          tester.element(find.byType(ProfilePage)),
        );
      });
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);

      await _capture(tester, 'avatar-profile-after.png');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('profile-avatar-edit-button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('profile-gender-field')), findsOneWidget);

      await _capture(tester, 'avatar-edit-after.png');
    } finally {
      debugNetworkImageHttpClientProvider = null;
    }
  });
}
