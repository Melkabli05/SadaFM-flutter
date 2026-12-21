import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/app/app.dart';
import 'package:sadafm_mobile/features/settings/presentation/providers/preferences_provider.dart';
import 'package:sadafm_mobile/design_system/platform_navigation.dart';

void main() {
  testWidgets('UIKit selection and badges follow the existing demo router', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final messenger = tester.binding.defaultBinaryMessenger;
    const support = MethodChannel('sadafm/native_tabs');
    const codec = StandardMethodCodec();
    const paramsCodec = StandardMessageCodec();
    final updates = <Map<Object?, Object?>>[];
    MethodChannel? native;
    Map<Object?, Object?>? creation;
    messenger.setMockMethodCallHandler(support, (call) async {
      expect(call.method, 'isAvailable');
      return true;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final args = call.arguments as Map;
        expect(args['viewType'], 'sadafm/native_tabs/bar');
        creation = paramsCodec.decodeMessage(
          args['params'] == null
              ? null
              : ByteData.sublistView(args['params'] as Uint8List),
        ) as Map<Object?, Object?>;
        final name = 'sadafm/native_tabs/bar/${args['id']}';
        native = MethodChannel(name);
        messenger.setMockMethodCallHandler(native!, (call) async {
          if (call.method == 'update') {
            updates.add(call.arguments as Map<Object?, Object?>);
          }
          return null;
        });
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(support, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      if (native != null) messenger.setMockMethodCallHandler(native!, null);
    });

    await tester.pumpWidget(const ProviderScope(child: SadaApp.preview()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sada-uikit-tabs')), findsOneWidget);
    expect(creation!['selectedId'], 'rooms');
    final items = (creation!['items'] as List).cast<Map>();
    expect(items.map((item) => item['id']), [
      'rooms',
      'people',
      'chats',
      'alerts',
      'profile',
    ]);
    expect(items[2]['badge'], '2');
    expect(items[0]['icon'], 'waveform');
    expect(find.byKey(const ValueKey('sada-nav-create')), findsOneWidget);

    Future<void> select(String id) async {
      await messenger.handlePlatformMessage(
        native!.name,
        codec.encodeMethodCall(MethodCall('select', id)),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    await select('people');
    expect(
      tester
          .widget<SadaPlatformNavigation>(find.byType(SadaPlatformNavigation))
          .selectedIndex,
      1,
    );
    expect(updates.last['selectedId'], 'people');
    expect(find.byKey(const ValueKey('sada-nav-create')), findsNothing);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(SadaApp)),
    );
    scope.read(localeProvider.notifier).select(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(updates.last['rtl'], isTrue);
    expect(updates.last['selectedId'], 'people');
    expect((updates.last['items'] as List)[1]['label'], 'الأشخاص');
    await select('not-a-tab');
    expect(updates.last['selectedId'], 'people');
    expect(tester.takeException(), isNull);
  });
}
