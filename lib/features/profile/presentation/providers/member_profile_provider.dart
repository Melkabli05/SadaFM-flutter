import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/models/profile_creation.dart';

final memberProfileProvider =
    AsyncNotifierProvider.autoDispose<MemberProfileController, MemberProfile?>(
      MemberProfileController.new,
      retry: (_, _) => null,
    );

class MemberProfileController extends AsyncNotifier<MemberProfile?> {
  late ProfileApi _api;
  ProfileApi? _unconfirmedCreate;

  @override
  Future<MemberProfile?> build() async {
    _api = ProfileApi(ref.watch(userClientProvider));
    return _load();
  }

  Future<MemberProfile?> _load([ProfileApi? api]) async {
    try {
      return MemberProfile.fromJson((await (api ?? _api).me()).data);
    } on ApiFailure catch (error) {
      if (error.status == 404 &&
          error.problemType == 'urn:SadaFM:user:problem:user-not-found') {
        return null;
      }
      rethrow;
    }
  }

  MemberProfile _updatedProfile(Object? response) =>
      MemberProfile.fromJson(response)
          .withPreservedSummaryFrom(state.asData?.value);

  /// Returns whether an optional avatar was saved. Profile success does not
  /// depend on a second profile read or an independent avatar request.
  Future<bool> create(
    ProfileCreation draft, {
    ({List<int> bytes, String contentType})? avatar,
  }) async {
    final api = _api;
    MemberProfile? found;
    if (identical(_unconfirmedCreate, api)) {
      // An inconclusive follow-up read must not lead to a second POST.
      found = await _load(api);
      if (!ref.mounted || !identical(_api, api)) return false;
      _unconfirmedCreate = null;
    }
    var reconciled = found != null;
    MemberProfile created;
    if (found != null) {
      created = found;
    } else {
      try {
        created = MemberProfile.fromJson((await api.create(draft)).data);
      } catch (error, stack) {
        // POST may have committed even when its response was lost.
        _unconfirmedCreate = api;
        try {
          found = await _load(api);
          _unconfirmedCreate = null;
        } catch (_) {
          // Keep the original submission error if this read also fails.
        }
        if (found == null) Error.throwWithStackTrace(error, stack);
        created = found;
        reconciled = true;
      }
    }
    if (!ref.mounted || !identical(_api, api)) return false;

    var avatarSaved = avatar == null;
    // Do not overwrite an avatar already committed by another client.
    if (avatar != null && (!reconciled || created.avatarUrl == null)) {
      final previous = created.avatarUrl;
      try {
        created = MemberProfile.fromJson(
          (await api.uploadAvatar(avatar.bytes, avatar.contentType)).data,
        ).withPreservedSummaryFrom(created);
        avatarSaved = true;
      } catch (_) {
        if (ref.mounted && identical(_api, api)) {
          try {
            final saved = await _load(api);
            if (saved != null && saved.avatarUrl != previous) {
              created = saved.withPreservedSummaryFrom(created);
              avatarSaved = true;
            }
          } catch (_) {
            // The account is valid; photo can be retried from Profile.
          }
        }
      }
    }
    if (ref.mounted && identical(_api, api)) {
      state = AsyncData(created);
      if (created.socialStats == null) {
        unawaited(_enrichCreatedSummary(api, created.id));
      }
    }
    return avatarSaved;
  }

  Future<void> _enrichCreatedSummary(ProfileApi api, String profileId) async {
    try {
      final saved = await _load(api);
      if (!ref.mounted || !identical(_api, api) || saved?.id != profileId) {
        return;
      }
      final current = state.asData?.value;
      if (current?.id != profileId || current?.socialStats != null) return;
      state = AsyncData(current!.withPreservedSummaryFrom(saved));
    } catch (_) {
      // Summary is optional. Never return a saved account to onboarding.
    }
  }

  Future<void> edit(
    String name,
    String bio, {
    String? username,
    ProfileDetails? details,
  }) async {
    try {
      final response = await _api.edit(
        name,
        bio,
        username: username,
        details: details,
      );
      if (ref.mounted) {
        state = AsyncData(_updatedProfile(response.data));
      }
    } catch (error) {
      try {
        final saved = await _load();
        if (saved != null &&
            saved.name == name &&
            saved.bio == bio &&
            (username == null || saved.username == username) &&
            (details == null || saved.details.matches(details))) {
          if (ref.mounted) state = AsyncData(saved);
          return;
        }
      } catch (_) {
        // Preserve the mutation error if the verification read also fails.
      }
      rethrow;
    }
  }

  Future<bool> isUsernameAvailable(String username) =>
      _api.isUsernameAvailable(username);

  Future<void> deleteAccount() async {
    try {
      await _api.deleteMe();
    } catch (error) {
      try {
        if (await _load() == null) {
          if (ref.mounted) state = const AsyncData(null);
          return;
        }
      } catch (_) {
        // Preserve the delete error if the verification read also fails.
      }
      rethrow;
    }
    if (ref.mounted) state = const AsyncData(null);
  }

  Future<void> uploadAvatar(List<int> image, String contentType) async {
    final before = state.asData?.value?.avatarUrl;
    try {
      final response = await _api.uploadAvatar(image, contentType);
      if (ref.mounted) state = AsyncData(_updatedProfile(response.data));
    } catch (error) {
      try {
        final saved = await _load();
        if (saved?.avatarUrl != before) {
          if (ref.mounted) state = AsyncData(saved);
          return;
        }
      } catch (_) {
        // Preserve the upload error when reconciliation also fails.
      }
      rethrow;
    }
  }

  Future<void> addLearning(
    String code, {
    String proficiencyLevel = 'BEGINNER',
  }) async {
    try {
      await _api.addLearning(code, proficiencyLevel: proficiencyLevel);
    } catch (error) {
      try {
        final matrix = await _languageMatrix();
        if (matrix.learningLanguages.any(
          (entry) =>
              entry.languageCode == code &&
              entry.proficiencyLevel == proficiencyLevel,
        )) {
          await _refresh();
          return;
        }
      } catch (_) {}
      rethrow;
    }
    await _refresh();
  }

  Future<void> removeLearning(String code) async {
    try {
      await _api.removeLearning(code);
    } catch (error) {
      try {
        final matrix = await _languageMatrix();
        if (!matrix.nativeLanguages.contains(code) &&
            !matrix.learningLanguages.any(
              (entry) => entry.languageCode == code,
            )) {
          await _refresh();
          return;
        }
      } catch (_) {}
      rethrow;
    }
    await _refresh();
  }

  Future<LanguageMatrix> _languageMatrix() async => LanguageMatrix.fromJson(
    (await _api.languages()).data as Map<String, dynamic>,
  );

  Future<void> _refresh() async {
    final profile = await _load();
    if (ref.mounted) state = AsyncData(profile);
  }
}
