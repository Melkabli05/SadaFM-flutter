import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/discovery/models/listed_room.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';

final roomDetailsProvider = FutureProvider.autoDispose
    .family<ListedRoom, String>(
      (ref, id) async => ListedRoom.fromJson(
        (await RoomApi(ref.watch(roomClientProvider)).room(id)).data
            as Map<String, dynamic>,
      ),
      retry: (_, _) => null,
    );
