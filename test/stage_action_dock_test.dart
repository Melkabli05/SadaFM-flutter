import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/expressive_toolbar.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

JoinedRoom _room({
  bool manager = false,
  bool host = false,
  bool seated = false,
  bool full = false,
  bool raised = false,
  bool invited = false,
}) => JoinedRoom.fromJson({
  'role': host
      ? 'HOST'
      : seated
      ? 'SPEAKER'
      : 'LISTENER',
  'isModerator': manager,
  'room': {
    'id': 'practice',
    'title': 'Conversation',
    'hostId': 'host',
    'targetLanguage': 'en',
    'participantCount': 3,
    'maxStageSeats': full ? 2 : 8,
  },
  'snapshot': {
    'speakers': [
      {'userId': 'host', 'displayName': 'Host'},
      if (full) {'userId': 'other', 'displayName': 'Guest'},
      if (seated) {'userId': 'self', 'displayName': 'Me'},
    ],
    'hostMuted': [],
    'handRaiseQueue': [if (raised) 'self'],
    'pendingInvites': [if (invited) 'self'],
    'microMic': false,
  },
});

Widget _dock(
  JoinedRoom room, {
  bool microphoneOn = false,
  bool canAct = true,
  bool withComposer = false,
  bool compact = false,
  bool foldKeyboard = false,
  bool canPublish = true,
  int? microMicSeconds,
  double textScale = 1,
  bool reduceMotion = true,
  Locale locale = const Locale('en'),
  ValueChanged<String>? onAction,
}) => MaterialApp(
  theme: SadaTheme.highContrastDark,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reduceMotion,
    ),
    child: child!,
  ),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: StageActions(
        room: room,
        composer: withComposer
            ? const TextField(key: ValueKey('composer-fixture'))
            : null,
        compact: compact,
        foldKeyboardIntoMore: foldKeyboard,
        keyboardAction: foldKeyboard ? const RoomHideKeyboardButton() : null,
        currentUserId: 'self',
        canAct: canAct,
        microphoneOn: microphoneOn,
        canPublish: canPublish,
        isMicroMicSeat: microMicSeconds != null,
        microMicSecondsRemaining: microMicSeconds,
        onJoinStage: () => onAction?.call('join'),
        onToggleRaisedHand: () => onAction?.call('hand'),
        onAcceptInvite: () => onAction?.call('accept'),
        onToggleMicrophone: () => onAction?.call('microphone'),
        onDeclineInvite: () => onAction?.call('decline'),
        onLeaveStage: () => onAction?.call('leave-stage'),
        onExtendMicroMic: () => onAction?.call('extend'),
        onJoinMicroMic: () {},
        onToggleMicroMic: (_) {},
        onLeaveRoom: withComposer ? null : () => onAction?.call('leave-room'),
        reactionAction: IconButton(
          tooltip: 'Reaction fixture',
          onPressed: () {},
          icon: const Icon(Icons.add_reaction_outlined),
        ),
        activityAction: IconButton(
          tooltip: 'Activity fixture',
          onPressed: () {},
          icon: const Icon(Icons.sports_esports_outlined),
        ),
        secondaryActions: [
          (
            label: 'Audio fixture',
            icon: Icons.hearing,
            onPressed: () => onAction?.call('audio'),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'stage invite is inline, disappears while typing, and respects capacity',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final actions = <String>[];
      Widget dock({bool compact = false, bool full = false}) => _dock(
        _room(invited: true, full: full),
        withComposer: true,
        compact: compact,
        onAction: actions.add,
      );
      final card = find.byKey(const ValueKey('room-stage-invitation'));
      final join = find.byKey(const ValueKey('room-stage-invite-join'));
      final decline = find.byKey(const ValueKey('room-stage-invite-decline'));
      await tester.pumpWidget(dock());
      expect(card, findsOneWidget);
      expect(find.byTooltip('Accept stage invitation'), findsNothing);
      expect(tester.getSize(join).height, greaterThanOrEqualTo(48));
      await tester.tap(join);
      await tester.tap(decline);
      expect(actions, ['accept', 'decline']);
      await tester.pumpWidget(dock(full: true));
      expect(find.text('Stage is full'), findsOneWidget);
      expect(tester.widget<FilledButton>(join).onPressed, isNull);
      await tester.pumpWidget(dock(compact: true));
      expect(card, findsNothing);
      expect(find.byTooltip('Accept stage invitation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('phone overflow offers keyboard dismissal and keeps the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _dock(
        _room(seated: true),
        compact: true,
        withComposer: true,
        foldKeyboard: true,
      ),
    );
    final field = find.byKey(const ValueKey('composer-fixture'));
    await tester.enterText(field, 'Unsent reply');
    await tester.tap(find.byKey(const ValueKey('room-toolbar-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide keyboard'));
    await tester.pumpAndSettle();
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    expect(editor.focusNode.hasFocus, isFalse);
    expect(editor.controller.text, 'Unsent reply');
    expect(tester.takeException(), isNull);
  });

  testWidgets('short-turn expiry keeps mic and exposes extension at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final actions = <String>[];
    final extension = find.byKey(const ValueKey('room-extend-micro-mic'));
    Widget dock(int seconds, {bool canAct = true}) => _dock(
      _room(seated: true),
      withComposer: true,
      microphoneOn: true,
      compact: true,
      microMicSeconds: seconds,
      canAct: canAct,
      onAction: actions.add,
    );
    await tester.pumpWidget(dock(20));
    expect(extension, findsNothing);
    expect(find.text('Your short turn · 20s left'), findsOneWidget);
    await tester.pumpWidget(dock(5));
    expect(extension, findsOneWidget);
    expect(tester.getSize(extension).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(extension);
    expect(actions, ['extend']);
    await tester.pumpWidget(dock(0));
    expect(find.text('Your short turn is up.'), findsOneWidget);
    expect(find.byTooltip('Mute'), findsOneWidget);
    await tester.pumpWidget(dock(0, canAct: false));
    expect(tester.widget<TextButton>(extension).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('integrated dock offers a visible hand action on phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final actions = <String>[];
    await tester.pumpWidget(
      _dock(_room(), withComposer: true, onAction: actions.add),
    );
    final field = find.byKey(const ValueKey('composer-fixture'));
    final hand = find.byTooltip('Raise hand');
    expect(tester.getCenter(field).dy, tester.getCenter(hand).dy);
    expect(tester.getSize(field).width, greaterThanOrEqualTo(130));
    expect(tester.getSize(hand).shortestSide, greaterThanOrEqualTo(48));
    expect(find.byKey(const ValueKey('room-toolbar-leave')), findsNothing);
    await tester.tap(hand);
    expect(actions, ['hand']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('integrated dock spans one row until compact or large text', (
    tester,
  ) async {
    final field = find.byKey(const ValueKey('composer-fixture'));
    final primary = find.byKey(const ValueKey('room-participation'));
    await tester.pumpWidget(_dock(_room(seated: true), withComposer: true));
    expect(tester.getCenter(field).dy, tester.getCenter(primary).dy);
    expect(find.byTooltip('Reaction fixture'), findsOneWidget);
    expect(find.byTooltip('Activity fixture'), findsOneWidget);

    await tester.pumpWidget(
      _dock(_room(seated: true), withComposer: true, compact: true),
    );
    expect(tester.getCenter(field).dy, lessThan(tester.getCenter(primary).dy));
    expect(find.byTooltip('Reaction fixture'), findsOneWidget);
    expect(find.byTooltip('Unmute'), findsOneWidget);

    await tester.pumpWidget(
      _dock(
        _room(),
        withComposer: true,
        locale: const Locale('ar'),
        textScale: 2,
      ),
    );
    expect(tester.getCenter(field).dy, lessThan(tester.getCenter(primary).dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a listening moderator cannot raise a hand into a full stage', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      _dock(_room(manager: true, full: true), onAction: actions.add),
    );
    expect(find.text('Stage is full'), findsOneWidget);
    expect(find.byTooltip('Raise hand'), findsNothing);
    expect(find.byTooltip('Unmute'), findsNothing);
    expect(actions, isEmpty);

    await tester.pumpWidget(_dock(_room(manager: true), onAction: actions.add));
    expect(find.text('Join the stage'), findsNothing);
    final join = find.byTooltip('Join the stage');
    expect(
      find.descendant(
        of: join,
        matching: find.byIcon(Icons.arrow_circle_up_outlined),
      ),
      findsOneWidget,
    );
    await tester.tap(join);
    expect(actions, ['join']);
    expect(find.byTooltip('Unmute'), findsNothing);
  });

  testWidgets(
    'a regular listener can lower a pending hand or decline an invite',
    (tester) async {
      final actions = <String>[];
      await tester.pumpWidget(
        _dock(_room(raised: true, full: true), onAction: actions.add),
      );
      await tester.tap(find.byTooltip('Lower hand'));
      expect(actions, ['hand']);
      await tester.pumpWidget(
        _dock(_room(invited: true), onAction: actions.add),
      );
      expect(find.byTooltip('Unmute'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('room-toolbar-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(actions, ['hand', 'decline']);
    },
  );

  testWidgets(
    'speaker can return to the audience while the host keeps the seat',
    (tester) async {
      final actions = <String>[];
      final back = find.byTooltip('Back to audience');
      await tester.pumpWidget(
        _dock(
          _room(seated: true),
          withComposer: true,
          microphoneOn: true,
          onAction: actions.add,
        ),
      );
      expect(find.byTooltip('Mute'), findsOneWidget);
      expect(back.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: back,
          matching: find.byIcon(Icons.arrow_circle_down_outlined),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(back).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(back);
      expect(actions, ['leave-stage']);

      await tester.pumpWidget(
        _dock(
          _room(seated: true),
          withComposer: true,
          compact: true,
          onAction: actions.add,
        ),
      );
      expect(back, findsNothing);
      await tester.tap(find.byKey(const ValueKey('room-toolbar-more')));
      await tester.pumpAndSettle();
      final fallback = find.widgetWithText(ListTile, 'Back to audience');
      expect(
        find.descendant(
          of: fallback,
          matching: find.byIcon(Icons.arrow_circle_down_outlined),
        ),
        findsOneWidget,
      );
      await tester.tap(fallback);
      await tester.pumpAndSettle();
      expect(actions, ['leave-stage', 'leave-stage']);

      await tester.pumpWidget(_dock(_room(seated: true, host: true)));
      expect(back, findsNothing);
    },
  );

  for (final (width, compact, language) in [
    (390.0, false, 'en'),
    (320.0, false, 'ar'),
    (320.0, true, 'ar'),
    (650.0, false, 'en'),
  ]) {
    testWidgets(
      'speaker mic is pinned right at $width ($language, compact $compact)',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final actions = <String>[];
        await tester.pumpWidget(
          _dock(
            _room(seated: true),
            withComposer: true,
            compact: compact,
            locale: Locale(language),
            textScale: language == 'ar' ? 2 : 1,
            onAction: actions.add,
          ),
        );
        await tester.pumpAndSettle();

        final dock = find.byKey(const ValueKey('room-composer-dock'));
        final mic = find.byKey(const ValueKey('room-participation'));
        final back = find.byKey(const ValueKey('room-return-to-audience'));
        expect(mic.hitTestable(), findsOneWidget);
        expect(
          tester.getRect(dock).right - tester.getRect(mic).right,
          lessThanOrEqualTo(10),
        );
        if (compact) {
          expect(back, findsNothing);
        } else {
          expect(back.hitTestable(), findsOneWidget);
          expect(
            tester.getCenter(mic).dx - tester.getCenter(back).dx,
            greaterThan(120),
          );
        }
        await tester.tap(mic);
        expect(actions, ['microphone']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('mute remains available until an open microphone is off', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      _dock(
        _room(manager: true, full: true),
        microphoneOn: true,
        canAct: false,
        canPublish: false,
        onAction: actions.add,
      ),
    );
    await tester.tap(find.byTooltip('Mute'));
    expect(actions, ['microphone']);
  });

  testWidgets('the dock keeps the primary control reachable in narrow RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _dock(_room(seated: true), textScale: 2, locale: const Locale('ar')),
    );
    final dock = find.byType(StageActions);
    final locale = AppLocalizations.of(tester.element(dock))!;
    final primary = find.byTooltip(locale.unmute);
    final leave = find.byKey(const ValueKey('room-toolbar-leave'));
    final more = find.byKey(const ValueKey('room-toolbar-more'));
    expect(Directionality.of(tester.element(dock)), TextDirection.rtl);
    expect(tester.getSize(primary).height, greaterThanOrEqualTo(48));
    expect(find.byType(SadaExpressiveToolbar), findsOneWidget);
    expect(tester.getCenter(leave).dy, tester.getCenter(primary).dy);
    expect(tester.getSize(leave), const Size(56, 56));
    expect(tester.getSize(more), const Size(48, 48));
    expect(tester.getCenter(leave).dx, lessThan(tester.getCenter(primary).dx));
    expect(tester.takeException(), isNull);
  });
  testWidgets('shape follows confirmed mute state without moving the target', (
    tester,
  ) async {
    await tester.pumpWidget(_dock(_room(seated: true)));
    final primary = find.byKey(const ValueKey('room-participation'));
    final surface = find.byKey(const ValueKey('room-primary-shape'));
    final rect = tester.getRect(primary);
    expect(tester.widget<Material>(surface).shape, isA<CircleBorder>());
    await tester.pumpWidget(_dock(_room(seated: true), microphoneOn: true));
    expect(tester.widget<Material>(surface).shape, SadaShapes.large);
    expect(tester.widget<Material>(surface).animationDuration, Duration.zero);
    expect(tester.getRect(primary), rect);
  });

  testWidgets(
    'expressive spring morphs and settles without moving the hit target',
    (tester) async {
      await tester.pumpWidget(_dock(_room(seated: true), reduceMotion: false));
      final primary = find.byKey(const ValueKey('room-participation'));
      final surface = find.byKey(const ValueKey('room-primary-shape'));
      final rect = tester.getRect(primary);
      await tester.pumpWidget(
        _dock(_room(seated: true), microphoneOn: true, reduceMotion: false),
      );
      await tester.pump(const Duration(milliseconds: 24));
      expect(tester.widget<Material>(surface).shape, isNot(SadaShapes.large));
      expect(tester.getRect(primary), rect);
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(surface).shape, SadaShapes.large);
      expect(tester.getRect(primary), rect);
    },
  );

  testWidgets('stage dock has labeled accessible targets in 200% Arabic RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _dock(
        _room(seated: true),
        locale: const Locale('ar'),
        textScale: 2,
        microphoneOn: true,
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('audio is in More and Leave is a separate action', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(_dock(_room(seated: true), onAction: actions.add));
    expect(find.text('Audio fixture'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('room-toolbar-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audio fixture'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-toolbar-leave')));
    expect(actions, ['audio', 'leave-room']);
  });
}
