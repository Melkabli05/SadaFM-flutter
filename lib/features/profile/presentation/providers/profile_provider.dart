import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/profile/models/profile_data.dart';

final profileProvider = NotifierProvider<ProfileController, ProfileData>(
  ProfileController.new,
);

class ProfileController extends Notifier<ProfileData> {
  @override
  ProfileData build() => const ProfileData('Jilali', '');
  void update(String name, String bio, {Map<String, String>? learning}) {
    if (name.trim().isEmpty) return;
    state = ProfileData(
      name.trim(),
      bio.trim(),
      learning: Map.unmodifiable(learning ?? state.learning),
    );
  }
}
