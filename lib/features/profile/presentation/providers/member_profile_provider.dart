import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/member_profile.dart';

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
      if (ref.mounted) state = AsyncData(MemberProfile.fromJson(response.data));
    } catch (error) {
      // A lost response can follow a successful create. Reconcile before offering another submit.
      final saved = await _load();
      if (saved == null) rethrow;
      if (ref.mounted) state = AsyncData(saved);
    }
  }

  Future<void> edit(String name, String bio) async {
    final response = await _api.edit(name, bio);
    if (ref.mounted) state = AsyncData(MemberProfile.fromJson(response.data));
  }

  Future<void> uploadAvatar(List<int> image, String contentType) async {
    final before = state.asData?.value?.avatarUrl;
    try {
      final response = await _api.uploadAvatar(image, contentType);
      if (ref.mounted) state = AsyncData(MemberProfile.fromJson(response.data));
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

  Future<void> addLearning(String code) async {
    await _api.addLearning(code);
    final profile = await _load();
    if (ref.mounted) state = AsyncData(profile);
  }
}
