import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';

void main() {
  testWidgets('offline GIFs use a searchable poster grid and post inline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SadaApp.preview(),
      ),
    );
    await tester.pumpAndSettle();
    final join = find.text('Join room').first;
    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-comment-tools')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a GIF'));
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('room-gif-search'));
    final grid = find.byKey(const ValueKey('room-gif-results'));
    expect(search, findsOneWidget);
    expect(grid, findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Good vibes'), findsNothing);
    await tester.tap(find.widgetWithText(FilterChip, 'Laugh'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('room-gif-tile-laugh')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-gif-tile-wave')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('room-gif-tile-laugh')));
    await tester.pumpAndSettle();

    final sent = container.read(roomSessionProvider).comments.single;
    expect(sent.text, isEmpty);
    expect(sent.gif?.isAsset, isTrue);
    expect(find.byKey(const ValueKey('demo-room-inline-gif')), findsOneWidget);
    final frames = await tester.runAsync(() async {
      final bytes = await rootBundle.load(sent.gif!.url);
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      try {
        return codec.frameCount;
      } finally {
        codec.dispose();
      }
    });
    expect(frames, greaterThan(1));
    expect(tester.takeException(), isNull);
  });
}
