import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoSheetRoute;
import 'package:sadafm_mobile/design_system/content_sheet.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/core/platform/device_timezone.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_details_editor.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_edit_controls.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_editor_form.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class ProfileEditorSheet extends ConsumerStatefulWidget {
  const ProfileEditorSheet({required this.member, super.key});

  final MemberProfile member;

  @override
  ConsumerState<ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends ConsumerState<ProfileEditorSheet>
    with RestorationMixin {
  static final _usernamePattern = RegExp(r'^[a-z0-9_.]{3,30}$');

  late final _name = RestorableTextEditingController(text: widget.member.name);
  late final _bio = RestorableTextEditingController(text: widget.member.bio);
  late final _username = RestorableTextEditingController(
    text: widget.member.username,
  );
  late final _detailsDraft = RestorableString(
    jsonEncode(widget.member.details.toJson()),
  );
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
  String? get restorationId => 'profile_editor';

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

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_name, 'display_name');
    registerForRestoration(_bio, 'bio');
    registerForRestoration(_username, 'username');
    registerForRestoration(_detailsDraft, 'profile_details');
    final details = ProfileDetails.fromJson(
      jsonDecode(_detailsDraft.value) as Map<String, dynamic>,
    );
    _interests
      ..clear()
      ..addAll(details.interests);
    _learningObjectives
      ..clear()
      ..addAll(details.learningObjectives);
    _availability
      ..clear()
      ..addAll(details.availability);
    _timezone = details.timezone;
    _ensureTimezoneLoaded(_availability.isNotEmpty);
    if (_usernameChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _checkUsername(_username.value.text);
      });
    }
  }

  bool get _usernameChanged =>
      _username.value.text.trim() != widget.member.username;

  ProfileDetails get _editedDetails => ProfileDetails(
    interests: _interests.toList(),
    learningObjectives: _learningObjectives.toList(),
    availability: _availability.toList(),
    timezone: _timezone ?? (_availability.isEmpty ? null : _deviceTimezone),
  );

  bool get _detailsChanged => !_editedDetails.matches(widget.member.details);

  bool get _canSave =>
      !_isSaving &&
      _name.value.text.trim().isNotEmpty &&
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
    _detailsDraft.dispose();
    super.dispose();
  }

  void _saveDetailsDraft() {
    _detailsDraft.value = jsonEncode(_editedDetails.toJson());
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
      _saveDetailsDraft();
    });
  }

  void _toggleObjective(String code) {
    setState(() {
      if (_learningObjectives.contains(code)) {
        _learningObjectives.remove(code);
      } else if (_learningObjectives.length < 4) {
        _learningObjectives.add(code);
      }
      _saveDetailsDraft();
    });
  }

  void _applyAvailabilityPreset(List<AvailabilityEntry> entries) {
    setState(() {
      _availability
        ..clear()
        ..addAll(entries);
      _saveDetailsDraft();
    });
    _ensureTimezoneLoaded(entries.isNotEmpty);
  }

  void _toggleAvailability(AvailabilityEntry entry) {
    setState(() {
      if (!_availability.add(entry)) _availability.remove(entry);
      _saveDetailsDraft();
    });
    _ensureTimezoneLoaded(_availability.isNotEmpty);
  }

  void _ensureTimezoneLoaded(bool needed) {
    if (needed && !_timezoneRequested) _loadDeviceTimezone();
  }

  void _useDeviceTimezone() {
    setState(() {
      _timezone = _deviceTimezone;
      _saveDetailsDraft();
    });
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
        _username.value.text.trim() != candidate) {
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
            _name.value.text.trim(),
            _bio.value.text.trim(),
            username: _usernameChanged ? _username.value.text.trim() : null,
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
  Widget build(BuildContext context) {
    final appleSheet = ModalRoute.of(context) is CupertinoSheetRoute;
    return PopScope(
      canPop: !_isSaving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: appleSheet
                ? double.infinity
                : MediaQuery.sizeOf(context).height * .88,
          ),
          child: Column(
            mainAxisSize: appleSheet ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (appleSheet)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.md,
                    Space.sm,
                    Space.sm,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            context.l.editProfile,
                            style: context.text.sheetTitle,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        minimumSize: const Size.square(48),
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.pop(context),
                        child: Text(context.l.cancel),
                      ),
                    ],
                  ),
                ),
              Flexible(
                fit: appleSheet ? FlexFit.tight : FlexFit.loose,
                child: SingleChildScrollView(
                  controller: sadaSheetScrollController(context),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.md,
                    0,
                    Space.md,
                    Space.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Space.sm,
                    children: [
                      if (!appleSheet)
                        Row(
                          spacing: Space.sm,
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  context.l.editProfile,
                                  style: context.text.sheetTitle,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .closeButtonTooltip,
                              onPressed: _isSaving
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ProfileEditorForm(
                        nameController: _name.value,
                        bioController: _bio.value,
                        usernameController: _username.value,
                        usernameStatus: _usernameStatus,
                        isSaving: _isSaving,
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
                          onUseDeviceTimezone: _useDeviceTimezone,
                          onRetryTimezone: _loadDeviceTimezone,
                        ),
                        onUsernameChanged: _checkUsername,
                        onNameChanged: (_) => setState(() {}),
                        onRetryUsernameCheck: () =>
                            _checkUsername(_username.value.text),
                      ),
                    ],
                  ),
                ),
              ),
              ProfileEditSaveBar(
                onSave: _canSave ? _save : null,
                saving: _isSaving,
                message: switch (_error) {
                  final String text => _feedback(context, text),
                  final Object error => _feedback(
                    context,
                    requestMessage(context, error),
                  ),
                  null => null,
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback(BuildContext context, String message) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: context.text.bodySmall?.copyWith(color: context.colors.error),
    ),
  );
}
