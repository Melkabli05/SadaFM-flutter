import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/connections/presentation/providers/member_relationships.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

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
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final muted = await _readMutedPreference();
      if (mounted) setState(() => _muted = muted);
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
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
      try {
        final currentMuted = await _readMutedPreference();
        if (currentMuted == muted) {
          if (mounted) setState(() => _muted = currentMuted);
          return;
        }
      } catch (_) {}
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      Space.page,
      Space.md,
      Space.page,
      MediaQuery.viewInsetsOf(context).bottom + Space.xxxl,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isLoading)
          _buildLoadingState(context)
        else if (_loadError != null)
          RequestFeedback(_loadError!, _loadPreference)
        else if (_muted != null)
          _buildPreferenceSwitch(context),
      ],
    ),
  );

  Widget _buildLoadingState(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(context.l.liveNotifications, style: context.text.sheetTitle),
      const SizedBox(height: Space.md),
      const Center(child: SadaLoadingIndicator(expressive: true)),
    ],
  );

  Widget _buildPreferenceSwitch(BuildContext context) =>
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.liveNotifications),
        subtitle: Text(
          context.l.liveNotificationsDescription(widget.memberName),
        ),
        value: !_muted!,
        onChanged: _isSaving ? null : (enabled) => _setMuted(!enabled),
      );
}
