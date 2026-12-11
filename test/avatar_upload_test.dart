import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/avatar_upload_control.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

class _Picker extends ImagePicker {
  _Picker(this.result);
  final XFile? result;
  ImageSource? source;
  double? maxWidth, maxHeight;
  int? quality;
  bool? fullMetadata;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    this.source = source;
    this.maxWidth = maxWidth;
    this.maxHeight = maxHeight;
    quality = imageQuality;
    fullMetadata = requestFullMetadata;
    return result;
  }
}

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('compresses the selected photo and uploads it once', (
    tester,
  ) async {
    final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
    final picker = _Picker(
      XFile.fromData(bytes, mimeType: 'image/jpeg', name: 'portrait.jpg'),
    );
    final uploads = <(List<int>, String)>[];
    await tester.pumpWidget(
      _app(
        AvatarUploadControl(
          createPicker: () => picker,
          upload: (image, type) async => uploads.add((image, type)),
        ),
      ),
    );

    await tester.tap(find.text('Change profile picture'));
    await tester.pumpAndSettle();

    expect(picker.source, ImageSource.gallery);
    expect(picker.maxWidth, 1024);
    expect(picker.maxHeight, 1024);
    expect(picker.quality, 88);
    expect(picker.fullMetadata, isFalse);
    expect(uploads, [(bytes, 'image/jpeg')]);
    expect(find.text('Profile picture updated'), findsOneWidget);
  });

  testWidgets('cancelling the photo picker preserves the current picture', (
    tester,
  ) async {
    final picker = _Picker(null);
    var uploads = 0;
    await tester.pumpWidget(
      _app(
        AvatarUploadControl(
          createPicker: () => picker,
          upload: (_, _) async {
            uploads++;
          },
        ),
      ),
    );

    await tester.tap(find.text('Change profile picture'));
    await tester.pumpAndSettle();

    expect(uploads, 0);
    expect(find.text('Profile picture updated'), findsNothing);
  });

  testWidgets('accepts compressed iPhone photos using their actual format', (
    tester,
  ) async {
    final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
    final picker = _Picker(
      XFile.fromData(bytes, mimeType: 'image/heic', name: 'portrait.heic'),
    );
    final uploads = <(List<int>, String)>[];
    await tester.pumpWidget(
      _app(
        AvatarUploadControl(
          createPicker: () => picker,
          upload: (image, type) async => uploads.add((image, type)),
        ),
      ),
    );

    await tester.tap(find.text('Change profile picture'));
    await tester.pumpAndSettle();

    expect(uploads, [(bytes, 'image/jpeg')]);
  });

  testWidgets('rejects unsupported image data before upload', (tester) async {
    final picker = _Picker(
      XFile.fromData(
        Uint8List.fromList([0x47, 0x49, 0x46, 0x38]),
        mimeType: 'image/gif',
        name: 'portrait.gif',
      ),
    );
    var uploads = 0;
    await tester.pumpWidget(
      _app(
        AvatarUploadControl(
          createPicker: () => picker,
          upload: (_, _) async {
            uploads++;
          },
        ),
      ),
    );

    await tester.tap(find.text('Change profile picture'));
    await tester.pumpAndSettle();

    expect(uploads, 0);
    expect(find.text('Choose a JPEG or PNG image.'), findsOneWidget);
  });

  testWidgets('rejects photos larger than the service upload limit', (
    tester,
  ) async {
    final bytes = Uint8List(5 * 1024 * 1024 + 1)
      ..[0] = 0xff
      ..[1] = 0xd8
      ..[2] = 0xff;
    final picker = _Picker(
      XFile.fromData(bytes, mimeType: 'image/jpeg', name: 'portrait.jpg'),
    );
    var uploads = 0;
    await tester.pumpWidget(
      _app(
        AvatarUploadControl(
          createPicker: () => picker,
          upload: (_, _) async {
            uploads++;
          },
        ),
      ),
    );

    await tester.tap(find.text('Change profile picture'));
    await tester.pumpAndSettle();

    expect(uploads, 0);
    expect(find.text('Image must be 5 MB or less.'), findsOneWidget);
  });

  testWidgets('versioned service avatar paths resolve without credentials', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PersonAvatar(
            'Amina',
            imageUrl: '/api/v1/users/member/avatar/123',
            imageOrigin: Uri.https('users.test'),
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as NetworkImage).url,
      'https://users.test/api/v1/users/member/avatar/123',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PersonAvatar('Amina', imageUrl: 'http://untrusted.test/a.jpg'),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
    expect(find.text('A'), findsOneWidget);
  });
}
