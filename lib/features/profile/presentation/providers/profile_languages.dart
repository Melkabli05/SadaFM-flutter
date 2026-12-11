import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/profile_api.dart';
import 'package:sadafm_mobile/features/profile/models/language_matrix.dart';

final profileLanguagesProvider = FutureProvider.autoDispose
    .family<LanguageMatrix, String>((ref, userId) async {
      final response = await ProfileApi(ref.watch(userClientProvider))
          .languages(id: userId);
      return LanguageMatrix.fromJson(response.data as Map<String, dynamic>);
    }, retry: (_, _) => null);
