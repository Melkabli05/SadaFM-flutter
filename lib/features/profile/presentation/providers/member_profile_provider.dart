import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

final memberProfileProvider =
    AsyncNotifierProvider.autoDispose<MemberProfileController, MemberProfile?>(
      MemberProfileController.new,
      retry: (_, _) => null,
    );

class MemberProfileController extends AsyncNotifier<MemberProfile?> {
  late ProfileApi _api;

  @override
  Future<MemberProfile?> build() async {
    _api = ProfileApi(ref.watch(userClientProvider));
    return _load();
  }

  Future<MemberProfile?> _load() async {
    try {
      return MemberProfile.fromJson((await _api.me()).data);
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

  Future<void> create(
    String name,
    String nativeLanguage,
    String gender,
    String? learning,
  ) async {
    try {
      final response = await _api.create(
        name,
        nativeLanguage,
        gender,
        learning,
      );
      final created = MemberProfile.fromJson(response.data);
      var profile = created;
      try {
        profile = await _load() ?? profile;
      } catch (_) {
        profile = created;
      }
      if (ref.mounted) state = AsyncData(_updatedProfile(profile));
    } catch (error) {
      // A lost response can follow a successful create. Reconcile before offering another submit.
      final saved = await _load();
      if (saved == null) rethrow;
      if (ref.mounted) state = AsyncData(saved);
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
