import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/expressive_toolbar.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_invitation_prompt.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_comment_input.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

JoinedRoom _room({
  bool manager = false,
  bool host = false,
  bool seated = false,
  bool full = false,
  bool raised = false,
  bool invited = false,
  String? inviterId,
  String? inviteExpiry,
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
    'audience': {
      'audiencePreview': [
        {'userId': 'mod', 'displayName': 'Leila'},
      ],
    },
    'hostMuted': [],
    'handRaiseQueue': [if (raised) 'self'],
    'pendingInvites': [if (invited) 'self'],
    if (inviterId != null)
      'pendingInviteDetails': [
        {'userId': 'unrelated', 'inviterId': 'host'},
        {'userId': 'self', 'inviterId': inviterId, 'expiresAt': inviteExpiry},
      ],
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
  bool adaptiveActivity = false,
  bool canPublish = true,
  int? microMicSeconds,
  double textScale = 1,
  bool reduceMotion = true,
  Locale locale = const Locale('en'),
  ValueChanged<String>? onAction,
  ValueNotifier<bool>? inviteStageFull,
}) {
  Widget stage(JoinedRoom room) => Padding(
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
      compactActivityAction: adaptiveActivity
          ? (
              label: 'Open activity fixture',
              icon: Icons.sports_esports_outlined,
              onPressed: () => onAction?.call('activity'),
            )
          : null,
      secondaryActions: [
        (
          label: 'Audio fixture',
          icon: Icons.hearing,
          onPressed: () => onAction?.call('audio'),
        ),
      ],
    ),
  );
  return MaterialApp(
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
      body: inviteStageFull == null
          ? stage(room)
          : ValueListenableBuilder(
              valueListenable: inviteStageFull,
              builder: (_, full, _) => stage(_room(invited: true, full: full)),
            ),
    ),
  );
}

void main() {
  testWidgets('keyboard always folds activity access into More', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [320.0, 700.0, 900.0]) {
      tester.view.physicalSize = Size(width, 844);
      final actions = <String>[];
      await tester.pumpWidget(
        _dock(
          _room(seated: true, host: true),
          withComposer: true,
          compact: true,
          foldKeyboard: true,
          adaptiveActivity: true,
          textScale: 2,
          onAction: actions.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Activity fixture'), findsNothing);
      final more = find.byKey(const ValueKey('room-toolbar-more'));
      expect(more, findsOneWidget);
      await tester.tap(more);
      await tester.pumpAndSettle();
      final activity = find.text('Open activity fixture');
      await tester.ensureVisible(activity);
      await tester.tap(activity);
      await tester.pumpAndSettle();
      expect(actions, ['activity']);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'stage invitation is centered, stays current, and respects capacity',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final actions = <String>[];
      final fullStage = ValueNotifier(false);
      addTearDown(fullStage.dispose);
      await tester.pumpWidget(
        _dock(
          _room(invited: true),
          withComposer: true,
          onAction: actions.add,
          inviteStageFull: fullStage,
        ),
      );
      await tester.pumpAndSettle();
      final dialog = find.byKey(const ValueKey('room-stage-invitation'));
      final join = find.byKey(const ValueKey('room-stage-invite-join'));
      final decline = find.byKey(const ValueKey('room-stage-invite-decline'));
      expect(dialog, findsOneWidget);
      expect(find.text('Stage invitation'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('room-stage-invite-timer')),
        findsNothing,
      );
      expect(find.text('You’ll join muted.'), findsOneWidget);
      expect(
        find.ancestor(of: dialog, matching: find.byType(ScaleTransition)),
        findsNothing,
      );
      expect(
        tester.getCenter(
          find.descendant(
            of: dialog,
            matching: find.byType(SingleChildScrollView),
          ),
        ),
        const Offset(195, 422),
      );
      expect(tester.getSize(join).height, greaterThanOrEqualTo(48));

      fullStage.value = true;
      await tester.pumpAndSettle();
      expect(find.text('Stage is full'), findsWidgets);
      expect(find.text('You’ll join muted.'), findsNothing);
      expect(tester.widget<FilledButton>(join).onPressed, isNull);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(actions, isEmpty);
      await tester.tap(find.byTooltip('Stage is full'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      await tester.tap(decline);
      await tester.pumpAndSettle();
      expect(actions, ['decline']);
      expect(dialog, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('live invite uses the verified sender and a short scale-in', (
    tester,
  ) async {
    await tester.pumpWidget(
      _dock(
        _room(invited: true, inviterId: 'mod'),
        withComposer: true,
        reduceMotion: false,
      ),
    );
    await tester.pump();
    final scale = find.ancestor(
      of: find.byKey(const ValueKey('room-stage-invitation')),
      matching: find.byType(ScaleTransition),
    );
    expect(
      tester.widget<ScaleTransition>(scale).scale.value,
      closeTo(.96, .01),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(scale).scale.value, 1);
    expect(find.text('Leila invited you to speak'), findsOneWidget);
    expect(find.text('Host invited you to speak'), findsNothing);
    expect(
      tester.widget<PersonAvatar>(find.byType(PersonAvatar)).name,
      'Leila',
    );
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('Leila invited you to speak'), findsNothing);
  });

  test('live stage timer reads only the verified recipient deadline', () {
    final room = _room(
      invited: true,
      inviterId: 'mod',
      inviteExpiry: '2026-12-21T21:16:00Z',
    );
    expect(
      room.stageInviteExpiryFor('self'),
      DateTime.utc(2026, 12, 21, 21, 16),
    );
    expect(room.stageInviteExpiryFor('someone-else'), isNull);
    expect(_room(invited: true).stageInviteExpiryFor('self'), isNull);
  });

  test('missing sender never falls back to the host', () {
    expect(_room(invited: true).stageInviterFor('self'), isNull);
    expect(
      _room(invited: true, inviterId: 'absent').stageInviterFor('self'),
      isNull,
    );
    expect(_room(inviterId: 'mod').stageInviterFor('self'), isNull);
  });

  testWidgets('stage invitation does not interrupt a composer draft', (
    tester,
  ) async {
    await tester.pumpWidget(
      _dock(_room(invited: true), withComposer: true, compact: true),
    );
    await tester.pumpAndSettle();
    final dialog = find.byKey(const ValueKey('room-stage-invitation'));
    expect(dialog, findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('composer-fixture')),
      'Keep me',
    );
    await tester.tap(find.byTooltip('Accept stage invitation'));
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Keep me'), findsOneWidget);
  });

  testWidgets('focused hardware-keyboard editor defers a new invite', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 570);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final editor = FocusNode();
    final pending = ValueNotifier(false);
    addTearDown(editor.dispose);
    addTearDown(pending.dispose);
    var responded = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: pending,
            builder: (_, active, _) => StageInvitationPrompt(
              active: active,
              offerAutomatically: true,
              hasSeat: true,
              editorFocus: editor,
              onJoin: () => responded = true,
              onDecline: () => responded = true,
              builder: (_) => TextField(focusNode: editor),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Draft');
    pending.value = true;
    await tester.pumpAndSettle();
    final dialog = find.byKey(const ValueKey('room-stage-invitation'));
    expect(dialog, findsNothing);
    editor.unfocus();
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
    expect(Directionality.of(tester.element(dialog)), TextDirection.rtl);
    expect(tester.takeException(), isNull);
    pending.value = false;
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    expect(find.text('Draft'), findsOneWidget);
    expect(responded, isFalse);
  });

  testWidgets('countdown follows the deadline and expires without accepting', (
    tester,
  ) async {
    final start = DateTime.utc(2026, 12, 21, 21);
    var now = start;
    var responses = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: StageInvitationPrompt(
            active: true,
            offerAutomatically: true,
            hasSeat: true,
            deadline: start.add(stageInvitationDuration),
            now: () => now,
            onJoin: () => responses++,
            onDecline: () => responses++,
            builder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final ring = find.byKey(const ValueKey('room-stage-invite-ring'));
    expect(find.text('60s left'), findsOneWidget);
    expect(tester.widget<CircularProgressIndicator>(ring).value, 1);
    now = start.add(const Duration(seconds: 51));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('9s left'), findsOneWidget);
    expect(tester.widget<CircularProgressIndicator>(ring).value, .15);
    now = start.add(stageInvitationDuration);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Invitation expired.'), findsOneWidget);
    expect(find.byKey(const ValueKey('room-stage-invite-join')), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(responses, 0);
  });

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
