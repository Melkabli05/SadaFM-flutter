import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSheetRoute;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sadafm_mobile/design_system/content_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

Future<void> showLiveNotificationsSurface(
  BuildContext context,
  WidgetBuilder builder,
) async {
  if (MediaQuery.sizeOf(context).width >= SadaBreakpoints.medium) {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        constraints: const BoxConstraints(
          maxWidth: SadaBreakpoints.modalMaxWidth,
        ),
        child: builder(context),
      ),
    );
  } else if (!kIsWeb && Theme.of(context).platform == TargetPlatform.iOS) {
    await showSadaContentSheet<void>(
      context: context,
      builder: builder,
      isScrollControlled: true,
    );
  } else {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: SadaMotion.controlSheet(context),
      constraints: const BoxConstraints(
        maxWidth: SadaBreakpoints.modalMaxWidth,
      ),
      builder: builder,
    );
  }
}

/// One close action and a scrollable surface for live and preview preferences.
class LiveNotificationsContent extends StatelessWidget {
  const LiveNotificationsContent({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      controller: sadaSheetScrollController(context),
      padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l.liveNotifications,
                    style: context.text.sectionTitle,
                  ),
                ),
              ),
              if (ModalRoute.of(context) is! CupertinoSheetRoute)
                IconButton(
                  tooltip: context.l.close,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
            ],
          ),
          child,
        ],
      ),
    ),
  );
}

/// The same adaptive switch and native containment for preview and live data.
class LiveNotificationToggle extends StatelessWidget {
  const LiveNotificationToggle({
    required this.memberName,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final String memberName;
  final bool enabled;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    color: context.colors.surfaceContainerLow,
    shape: SadaShapes.surface,
    semanticContainer: false,
    child: SwitchListTile.adaptive(
      minTileHeight: Space.xxxxl,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
      secondary: const Icon(Icons.notifications_active_outlined),
      title: Text(context.l.liveNotificationsDescription(memberName)),
      value: enabled,
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Icon(Icons.check, size: 16)
            : null,
      ),
      onChanged: onChanged,
    ),
  );
}

class LiveNotificationsSheet extends ConsumerStatefulWidget {
  const LiveNotificationsSheet({
    required this.memberId,
    required this.memberName,
    super.key,
  });

  final String memberId, memberName;

  @override
  ConsumerState<LiveNotificationsSheet> createState() =>
      _LiveNotificationsSheetState();
}

class _LiveNotificationsSheetState
    extends ConsumerState<LiveNotificationsSheet> {
  bool _isLoading = true;
  bool _isSaving = false;
  bool? _muted;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadPreference);
  }

  Future<bool> _readMutedPreference() async {
    return ref
        .read(memberRelationshipActionsProvider)
        .liveNotificationsMuted(widget.memberId);
  }

  Future<void> _loadPreference() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final muted = await _readMutedPreference();
      if (mounted) setState(() => _muted = muted);
    } catch (error) {
      if (mounted) {
        setState(() {
          _muted = null;
          _loadError = error;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _setMuted(bool muted) async {
    if (_isSaving || _isLoading) return;
    setState(() {
      _isSaving = true;
      _loadError = null;
    });
    try {
      await ref
          .read(memberRelationshipActionsProvider)
          .setLiveNotificationsMuted(widget.memberId, muted: muted);
      if (mounted) setState(() => _muted = muted);
    } catch (error) {
      if (!mounted) return;
      bool? currentMuted;
      try {
        currentMuted = await _readMutedPreference();
      } catch (_) {
        // No known current value: do not present a possibly stale switch state.
      }
      if (mounted) {
        setState(() {
          _muted = currentMuted;
          _loadError = currentMuted == muted ? null : error;
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => LiveNotificationsContent(
    child: _isLoading
        ? const Padding(
            padding: EdgeInsets.all(Space.md),
            child: Center(
              child: SadaLoadingIndicator(expressive: true, showLabel: true),
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.sm,
            children: [
              if (_muted case final muted?)
                LiveNotificationToggle(
                  memberName: widget.memberName,
                  enabled: !muted,
                  onChanged: _isSaving
                      ? null
                      : (enabled) => _setMuted(!enabled),
                ),
              if (_isSaving)
                const Center(
                  child: SadaLoadingIndicator(strokeWidth: 2, showLabel: true),
                ),
              if (_loadError case final error?)
                Card.filled(
                  margin: EdgeInsets.zero,
                  color: context.colors.surfaceContainerHigh,
                  child: RequestFeedback(error, _loadPreference),
                ),
            ],
          ),
  );
}
