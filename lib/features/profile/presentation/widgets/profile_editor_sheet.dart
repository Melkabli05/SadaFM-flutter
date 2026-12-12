import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/platform/device_timezone.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_editor.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_form.dart';

class ProfileEditorSheet extends ConsumerStatefulWidget {
  const ProfileEditorSheet({required this.member, super.key});

  final MemberProfile member;

  @override
  ConsumerState<ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends ConsumerState<ProfileEditorSheet> {
  static final _usernamePattern = RegExp(r'^[a-z0-9_.]{3,30}$');

  late final _name = TextEditingController(text: widget.member.name);
  late final _bio = TextEditingController(text: widget.member.bio);
  late final _username = TextEditingController(text: widget.member.username);
  late final _interests = widget.member.details.interests.toSet();
  late final _learningObjectives = widget.member.details.learningObjectives
      .toSet();
  late final _availability = widget.member.details.availability.toSet();
  String? _timezone;
  String? _deviceTimezone;
  bool _timezoneLoading = true;
  bool _timezoneRequested = false;
  Timer? _usernameTimer;
  var _usernameRevision = 0;
  var _usernameStatus = ProfileUsernameStatus.unchanged;
  var _isSaving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _timezone = widget.member.details.timezone;
    if (_availability.isNotEmpty) {
      _loadDeviceTimezone();
    } else {
      _timezoneLoading = false;
    }
  }

  bool get _usernameChanged => _username.text.trim() != widget.member.username;

  ProfileDetails get _editedDetails => ProfileDetails(
    interests: _interests.toList(),
    learningObjectives: _learningObjectives.toList(),
    availability: _availability.toList(),
    timezone: _timezone ?? (_availability.isEmpty ? null : _deviceTimezone),
  );

  bool get _detailsChanged => !_editedDetails.matches(widget.member.details);

  bool get _canSave =>
      !_isSaving &&
      _name.text.trim().isNotEmpty &&
      (!_usernameChanged ||
          _usernameStatus == ProfileUsernameStatus.available) &&
      (!_detailsChanged ||
          _availability.isEmpty ||
          _editedDetails.timezone != null);

  @override
  void dispose() {
    _usernameTimer?.cancel();
    _name.dispose();
    _bio.dispose();
    _username.dispose();
    super.dispose();
  }

  void _checkUsername(String value) {
    _usernameTimer?.cancel();
    final revision = ++_usernameRevision;
    final candidate = value.trim();
    final nextStatus = candidate == widget.member.username
        ? ProfileUsernameStatus.unchanged
        : _usernamePattern.hasMatch(candidate)
        ? ProfileUsernameStatus.checking
        : ProfileUsernameStatus.invalid;

    setState(() {
      _usernameStatus = nextStatus;
      _error = null;
    });
    if (nextStatus != ProfileUsernameStatus.checking) return;

    _usernameTimer = Timer(
      const Duration(milliseconds: 350),
      () => _loadUsernameAvailability(candidate, revision),
    );
  }

  Future<void> _loadDeviceTimezone() async {
    _timezoneRequested = true;
    if (mounted) setState(() => _timezoneLoading = true);
    final timezone = await currentIanaTimezone();
    if (!mounted) return;
    setState(() {
      _deviceTimezone = timezone;
      _timezoneLoading = false;
    });
  }

  void _toggleInterest(String code) {
    setState(() {
      if (_interests.contains(code)) {
        _interests.remove(code);
      } else if (_interests.length < 8) {
        _interests.add(code);
      }
    });
  }

  void _toggleObjective(String code) {
    setState(() {
      if (_learningObjectives.contains(code)) {
        _learningObjectives.remove(code);
      } else if (_learningObjectives.length < 4) {
        _learningObjectives.add(code);
      }
    });
  }

  void _applyAvailabilityPreset(List<AvailabilityEntry> entries) {
    setState(() {
      _availability
        ..clear()
        ..addAll(entries);
    });
    _ensureTimezoneLoaded(entries.isNotEmpty);
  }

  void _toggleAvailability(AvailabilityEntry entry) {
    setState(() {
      if (!_availability.add(entry)) _availability.remove(entry);
    });
    _ensureTimezoneLoaded(_availability.isNotEmpty);
  }

  void _ensureTimezoneLoaded(bool needed) {
    if (needed && !_timezoneRequested) _loadDeviceTimezone();
  }

  Future<void> _loadUsernameAvailability(String candidate, int revision) async {
    var status = ProfileUsernameStatus.failed;
    try {
      final available = await ref
          .read(memberProfileProvider.notifier)
          .isUsernameAvailable(candidate);
      status = available
          ? ProfileUsernameStatus.available
          : ProfileUsernameStatus.taken;
    } catch (_) {
      // Keep profile editing available while clearly requiring a successful check.
    }

    if (!mounted ||
        revision != _usernameRevision ||
        _username.text.trim() != candidate) {
      return;
    }
    setState(() => _usernameStatus = status);
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(memberProfileProvider.notifier)
          .edit(
            _name.text.trim(),
            _bio.text.trim(),
            username: _usernameChanged ? _username.text.trim() : null,
            details: _detailsChanged ? _editedDetails : null,
          );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        final message = switch (error) {
          ApiFailure(
            problemType: 'urn:SadaFM:user:problem:username-change-too-soon',
          ) =>
            context.l.usernameChangeTooSoon,
          ApiFailure(problemType: 'urn:SadaFM:user:problem:username-taken') =>
            context.l.usernameTaken,
          _ => null,
        };
        setState(() => _error = message ?? error);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ProfileEditorForm(
        nameController: _name,
        bioController: _bio,
        usernameController: _username,
        usernameStatus: _usernameStatus,
        isSaving: _isSaving,
        canSave: _canSave,
        error: _error,
        detailsEditor: ProfileDetailsEditor(
          interests: _interests,
          learningObjectives: _learningObjectives,
          availability: _availability,
          timezone: _timezone,
          deviceTimezone: _deviceTimezone,
          timezoneLoading: _timezoneLoading,
          isSaving: _isSaving,
          onToggleInterest: _toggleInterest,
          onToggleObjective: _toggleObjective,
          onApplyPreset: _applyAvailabilityPreset,
          onToggleAvailability: _toggleAvailability,
          onUseDeviceTimezone: () => setState(() {
            _timezone = _deviceTimezone;
          }),
          onRetryTimezone: _loadDeviceTimezone,
        ),
        onUsernameChanged: _checkUsername,
        onNameChanged: (_) => setState(() {}),
        onRetryUsernameCheck: () => _checkUsername(_username.text),
        onSave: _save,
      ),
    ),
  );
}
