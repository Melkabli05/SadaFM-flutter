import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/data/notebook_api.dart';

final notebookApiProvider = Provider.autoDispose(
  (ref) => NotebookApi(ref.watch(userClientProvider)),
);
