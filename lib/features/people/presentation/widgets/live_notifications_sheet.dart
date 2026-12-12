import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';

class LiveNotificationsSheet extends ConsumerStatefulWidget {
  const LiveNotificationsSheet({required this.member, super.key});

  final MemberSummary member;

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
    final response = await ConnectionsApi(ref.read(userClientProvider))
        .liveNotifications(widget.member.id);
    final data = response.data;
    if (data is! Map<String, dynamic> || data['muted'] is! bool) {
      throw const FormatException('Invalid live notification preference');
    }
    return data['muted'] as bool;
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
      await ConnectionsApi(ref.read(userClientProvider))
          .updateLiveNotifications(widget.member.id, muted: muted);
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
      20,
      16,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 40,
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
      Text(context.l.liveNotifications, style: context.text.titleLarge),
      const SizedBox(height: 12),
      const LinearProgressIndicator(),
    ],
  );

  Widget _buildPreferenceSwitch(BuildContext context) =>
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(context.l.liveNotifications),
        subtitle: Text(
          context.l.liveNotificationsDescription(widget.member.name),
        ),
        value: !_muted!,
        onChanged: _isSaving ? null : (enabled) => _setMuted(!enabled),
      );
}
