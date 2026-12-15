import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/stage_actions.dart';
import 'package:sadafm_mobile/l10n/app_localizations.dart';

JoinedRoom _room({
  bool manager = false,
  bool seated = false,
  bool full = false,
  bool raised = false,
  bool invited = false,
}) => JoinedRoom.fromJson({
  'role': seated ? 'SPEAKER' : 'LISTENER',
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
  bool canPublish = true,
  double textScale = 1,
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
      disableAnimations: true,
    ),
    child: child!,
  ),
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: StageActions(
        room: room,
        currentUserId: 'self',
        canAct: canAct,
        microphoneOn: microphoneOn,
        canPublish: canPublish,
        isMicroMicSeat: false,
        microMicSecondsRemaining: null,
        onJoinStage: () => onAction?.call('join'),
        onToggleRaisedHand: () => onAction?.call('hand'),
        onAcceptInvite: () => onAction?.call('accept'),
        onToggleMicrophone: () => onAction?.call('microphone'),
        onDeclineInvite: () => onAction?.call('decline'),
        onLeaveStage: () => onAction?.call('leave-stage'),
        onExtendMicroMic: () {},
        onJoinMicroMic: () {},
        onToggleMicroMic: (_) {},
        mediaControls: [
          IconButton(
            tooltip: 'Reaction fixture',
            onPressed: () {},
            icon: const Icon(Icons.add_reaction_outlined),
          ),
          IconButton(
            tooltip: 'Audio fixture',
            onPressed: () {},
            icon: const Icon(Icons.hearing),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets('a listening moderator cannot raise a hand into a full stage', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      _dock(_room(manager: true, full: true), onAction: actions.add),
    );
    expect(find.text('Stage is full'), findsOneWidget);
    expect(find.text('Raise hand'), findsNothing);
    expect(find.text('Unmute'), findsNothing);
    expect(actions, isEmpty);

    await tester.pumpWidget(_dock(_room(manager: true), onAction: actions.add));
    await tester.tap(find.text('Join the stage'));
    expect(actions, ['join']);
    expect(find.text('Unmute'), findsNothing);
  });

  testWidgets(
    'a regular listener can lower a pending hand or decline an invite',
    (tester) async {
      final actions = <String>[];
      await tester.pumpWidget(
        _dock(_room(raised: true, full: true), onAction: actions.add),
      );
      await tester.tap(find.text('Lower hand'));
      expect(actions, ['hand']);
      await tester.pumpWidget(
        _dock(_room(invited: true), onAction: actions.add),
      );
      expect(find.text('Unmute'), findsNothing);
      await tester.tap(find.text('Decline'));
      expect(actions, ['hand', 'decline']);
    },
  );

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
    await tester.tap(find.text('Mute'));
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
    final primary = find.widgetWithText(FilledButton, locale.unmute);
    final audio = find.byTooltip('Audio fixture');
    expect(Directionality.of(tester.element(dock)), TextDirection.rtl);
    expect(tester.getSize(primary).height, greaterThanOrEqualTo(48));
    expect(
      tester.getTopLeft(audio).dy,
      greaterThan(tester.getTopLeft(primary).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
