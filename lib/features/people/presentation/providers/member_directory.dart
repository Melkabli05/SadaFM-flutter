import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/connections/data/connections_api.dart';
import 'package:sadafm_mobile/features/people/data/people_api.dart';
import 'package:sadafm_mobile/features/people/models/member_page.dart';

final memberPageProvider = FutureProvider.autoDispose
    .family<MemberPage, MemberQuery>((ref, q) async {
      final client = ref.watch(userClientProvider), api = PeopleApi(client);
      List rows;
      MemberQuery? next;
      if (q.list == 'following' || q.list == 'followers') {
        final id = ref.watch(memberProfileProvider).requireValue!.id;
        final page =
            (await ConnectionsApi(client).connections(
                  id,
                  following: q.list == 'following',
                  page: q.page,
                  size: 20,
                )).data
                as Map<String, dynamic>;
        rows = page['content'] as List;
        if ((q.page * 20) + rows.length < (page['total'] as int) &&
            rows.isNotEmpty) {
          next = (
            term: q.term,
            list: q.list,
            afterTime: null,
            afterId: null,
            page: q.page + 1,
          );
        }
      } else if (q.term.isNotEmpty) {
        rows = (await api.search(q.term)).data as List;
      } else {
        final page =
            (await api.matches(afterTime: q.afterTime, afterId: q.afterId)).data
                as Map<String, dynamic>;
        rows = page['content'] as List;
        if (page['hasNext'] == true) {
          next = (
            term: '',
            list: q.list,
            afterTime: page['nextAfterCreatedAt'] as String,
            afterId: page['nextAfterId'] as String,
            page: 0,
          );
        }
      }
      return MemberPage(
        rows.cast<Map<String, dynamic>>().map(MemberSummary.fromJson).toList(),
        next,
      );
    }, retry: (_, _) => null);
