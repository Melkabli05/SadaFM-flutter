import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/profile/data/demo_profile.dart';
import 'package:sadafm_mobile/features/profile/models/profile_data.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';

final profileProvider = NotifierProvider<ProfileController, ProfileData>(
  ProfileController.new,
);

class ProfileController extends Notifier<ProfileData> {
  @override
  ProfileData build() => demoProfile;
  void update(
    String name,
    String bio, {
    Map<String, String>? learning,
    ProfileDetails? details,
  }) {
    if (name.trim().isEmpty) return;
    state = state.withEdits(
      name.trim(),
      bio.trim(),
      learning: learning,
      details: details,
    );
  }
}
