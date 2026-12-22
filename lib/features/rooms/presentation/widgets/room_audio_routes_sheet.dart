import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        showCupertinoModalPopup;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/data/room_audio_routes.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_context_header.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

Future<void> showRoomAudioRoutes(BuildContext context, LiveVoice voice) async {
  final id = voice.roomId;
  if (id == null || !voice.connected || !voice.canSwitchAudioOutput) return;
  await showRoomSessionSheet<void>(
    context: context,
    voice: voice,
    showDragHandle: true,
    isScrollControlled: true,
    cupertinoBarrierLabel: usesCupertinoRoomControls(context)
        ? context.l.cancel
        : null,
    builder: (_) => ListenableBuilder(
      listenable: voice,
      builder: (context, _) => RoomAudioRoutesSheet(
        enabled:
            voice.roomId == id && voice.connected && !voice.audioOutputBusy,
        onPreference: (value) => voice.roomId == id && voice.connected
            ? voice.setSpeakerOutputPreferred(value)
            : Future.value(false),
      ),
    ),
  );
}

/// Offline fixtures only. No permissions, audio session or hardware reads.
Future<void> showPreviewRoomAudioRoutes(BuildContext context) async {
  final preview = RoomAudioRoutesSheet(
    enabled: true,
    onPreference: (_) async => false,
    platform: _PreviewAudioRoutes(),
    preview: true,
  );
  if (usesCupertinoRoomControls(context)) {
    await showCupertinoModalPopup<void>(
      context: context,
      barrierDismissible: true,
      semanticsDismissible: true,
      builder: (_) => preview,
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => preview,
    );
  }
}

class _PreviewAudioRoutes extends RoomAudioRoutePlatform {
  static const _choices = <RoomAudioRoute>[
    (id: 1, kind: RoomAudioRouteKind.speaker, name: null),
    (id: 2, kind: RoomAudioRouteKind.earpiece, name: null),
    (id: 3, kind: RoomAudioRouteKind.bluetooth, name: null),
  ];

  RoomAudioRoute _current = _choices.first;

  @override
  Future<RoomAudioRoutes> read() async =>
      (current: _current, choices: _choices);

  @override
  Future<bool> select(int id) async {
    final choice = _choices.where((route) => route.id == id).firstOrNull;
    if (choice == null) return false;
    _current = choice;
    return true;
  }
}

class RoomAudioRoutesSheet extends StatefulWidget {
  const RoomAudioRoutesSheet({
    required this.enabled,
    required this.onPreference,
    this.platform = const RoomAudioRoutePlatform(),
    this.preview = false,
    super.key,
  });

  final bool enabled, preview;
  final Future<bool> Function(bool) onPreference;
  final RoomAudioRoutePlatform platform;

  @override
  State<RoomAudioRoutesSheet> createState() => _RoomAudioRoutesSheetState();
}

class _RoomAudioRoutesSheetState extends State<RoomAudioRoutesSheet> {
  RoomAudioRoutes _routes = RoomAudioRoutePlatform.unavailable;
  Timer? _refreshTimer;
  bool _ready = false, _refreshing = false, _changing = false, _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    // Scoped to the open picker. The next read observes OS switches and
    // accessories being unplugged without a second room/session owner.
    if (!widget.preview) {
      _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed ||
            WidgetsBinding.instance.lifecycleState == null) {
          unawaited(_refresh());
        }
      });
    }
  }

  @override
  void didUpdateWidget(RoomAudioRoutesSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) unawaited(_refresh());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!widget.enabled || _refreshing) return;
    _refreshing = true;
    final routes = await widget.platform.read();
    _refreshing = false;
    if (!mounted || !widget.enabled) return;
    if (!_ready ||
        routes.current != _routes.current ||
        !listEquals(routes.choices, _routes.choices)) {
      setState(() {
        _routes = routes;
        _ready = true;
      });
    }
  }

  Future<void> _change(Future<bool> Function() select) async {
    if (!widget.enabled || _changing) return;
    setState(() {
      _changing = true;
      _failed = false;
    });
    final accepted = await select();
    if (!mounted) return;
    setState(() {
      _changing = false;
      _failed = !accepted;
    });
    await _refresh();
  }

  String _name(BuildContext context, RoomAudioRoute route) =>
      route.name ??
      switch (route.kind) {
        RoomAudioRouteKind.speaker => context.l.roomAudioSpeaker,
        RoomAudioRouteKind.earpiece => context.l.roomAudioEarpiece,
        RoomAudioRouteKind.headphones => context.l.roomAudioHeadphones,
        RoomAudioRouteKind.bluetooth => context.l.roomAudioBluetooth,
        RoomAudioRouteKind.other => context.l.roomAudioSystem,
      };

  IconData _icon(RoomAudioRouteKind kind) => switch (kind) {
    RoomAudioRouteKind.speaker => Icons.volume_up_outlined,
    RoomAudioRouteKind.earpiece => Icons.phone_iphone,
    RoomAudioRouteKind.headphones => Icons.headphones_outlined,
    RoomAudioRouteKind.bluetooth => Icons.bluetooth_audio,
    RoomAudioRouteKind.other => Icons.speaker_group_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final current = widget.enabled ? _routes.current : null;
    final enabled = _ready && widget.enabled && !_changing;
    final choices = [
      for (final route in _routes.choices)
        (
          label: _name(context, route),
          icon: _icon(route.kind),
          selected: route.id != null && route.id == current?.id,
          press: () => _change(() => widget.platform.select(route.id!)),
        ),
      if (_routes.choices.isEmpty) ...[
        (
          label: l.roomAudioPreferSpeaker,
          icon: Icons.volume_up_outlined,
          selected: false,
          press: () => _change(() => widget.onPreference(true)),
        ),
        (
          label: l.roomAudioPreferEarpiece,
          icon: Icons.phone_iphone,
          selected: false,
          press: () => _change(() => widget.onPreference(false)),
        ),
      ],
    ];
    final heading = widget.preview
        ? '${l.roomAudioOutput} · ${l.demoPreview}'
        : l.roomAudioOutput;
    final routeLabel = current == null
        ? l.roomAudioSystem
        : l.roomAudioPlayingOn(_name(context, current));
    final routeIsMarked = choices.any((choice) => choice.selected);
    final tips = [
      if (_ready)
        Semantics(
          liveRegion: true,
          label: routeLabel,
          excludeSemantics: true,
          child: routeIsMarked
              ? const SizedBox.square(dimension: 1)
              : Text(routeLabel),
        ),
      if (_ready && _routes.choices.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: Space.xs),
          child: Text(
            l.roomAudioAccessoryPriority,
            style: context.text.bodySmall,
          ),
        ),
      if (_failed)
        Semantics(
          liveRegion: true,
          child: Text(
            l.audioOutputFailed,
            style: TextStyle(color: context.colors.error),
          ),
        ),
    ];
    final summary = tips.isEmpty
        ? null
        : Column(mainAxisSize: MainAxisSize.min, children: tips);

    if (usesCupertinoRoomControls(context)) {
      return roomCupertinoSheetTheme(
        context,
        heading: heading,
        child: CupertinoActionSheet(
          title: Text(heading),
          message: summary,
          actions: [
            for (final choice in choices)
              CupertinoActionSheetAction(
                onPressed: () {
                  if (enabled && !choice.selected) choice.press();
                },
                child: Semantics(
                  enabled: enabled,
                  selected: choice.selected,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: Space.xs,
                    children: [
                      if (choice.selected)
                        ExcludeSemantics(
                          child: Icon(
                            Icons.check,
                            size: 18,
                            color: context.colors.primary,
                          ),
                        ),
                      Flexible(child: Text(choice.label)),
                    ],
                  ),
                ),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(heading, style: context.text.roomSheetTitle),
            if (summary case final content?)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: routeIsMarked && !_failed ? Space.xs : Space.sm,
                ),
                child: content,
              ),
            for (final choice in choices)
              ListTile(
                leading: Icon(choice.icon),
                title: Text(choice.label),
                titleTextStyle: context.text.bodyMedium,
                selected: choice.selected,
                trailing: choice.selected ? const Icon(Icons.check) : null,
                enabled: enabled,
                onTap: enabled && !choice.selected ? choice.press : null,
              ),
          ],
        ),
      ),
    );
  }
}
