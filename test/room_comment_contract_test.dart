import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sadafm_mobile/core/network/api_client.dart';
import 'package:sadafm_mobile/features/rooms/data/room_api.dart';
import 'package:sadafm_mobile/features/rooms/data/room_gif_search.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

void main() {
  test('comment mutations follow the voice-service DTO contract', () async {
    final requests = <http.Request>[];
    final api = RoomApi(
      ApiClient(
        origin: Uri.https('rooms.test'),
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/translation')) {
            return http.Response(
              jsonEncode({
                'commentId': 'comment-id',
                'status': 'UNAVAILABLE',
                'targetLanguage': 'fr',
              }),
              200,
            );
          }
          return http.Response('', 204);
        }),
        accessToken: () async => 'test-token',
      ),
    );

    await api.comment(
      'room-id',
      type: 'CORRECTION',
      content: 'I am agree with you.',
      correctedContent: 'I agree with you.',
      replyTo: 'original-id',
      tip: 'Use the simple present here.',
      mentions: const [
        RoomCommentMention(
          userId: 'member-id',
          offset: 0,
          length: 5,
          username: 'nora',
          displayName: 'Nora',
        ),
      ],
    );
    await api.comment(
      'room-id',
      type: 'GIF',
      content: 'https://static.klipy.com/example.gif',
      width: 240,
      height: 160,
    );
    await api.resolveCorrection('room-id', 'comment-id', 'ACCEPTED');
    final translation = await api.translateComment(
      'room-id',
      'comment-id',
      'fr',
    );

    expect(requests.map((request) => request.method), [
      'POST',
      'POST',
      'PUT',
      'POST',
    ]);
    expect(requests[0].url.path, '/api/v1/voice-rooms/room-id/comments');
    expect(jsonDecode(requests[0].body), {
      'type': 'CORRECTION',
      'content': 'I am agree with you.',
      'correctedContent': 'I agree with you.',
      'replyTo': 'original-id',
      'tip': 'Use the simple present here.',
      'mentions': [
        {
          'userId': 'member-id',
          'offset': 0,
          'length': 5,
          'username': 'nora',
          'displayName': 'Nora',
        },
      ],
    });
    expect(jsonDecode(requests[1].body), {
      'type': 'GIF',
      'content': 'https://static.klipy.com/example.gif',
      'width': 240,
      'height': 160,
    });
    expect(
      requests[2].url.path,
      endsWith('/comments/comment-id/correction-resolution'),
    );
    expect(jsonDecode(requests[2].body), {'status': 'ACCEPTED'});
    expect(requests[3].url.path, endsWith('/comments/comment-id/translation'));
    expect(jsonDecode(requests[3].body), {'targetLanguage': 'fr'});
    expect((translation.data as Map<String, dynamic>)['status'], 'UNAVAILABLE');
    expect(
      requests.every(
        (request) => request.headers['authorization'] == 'Bearer test-token',
      ),
      isTrue,
    );
  });

  test('joined-room comments parse learning and media metadata', () {
    final message = RoomMessage.fromJson({
      'id': 'comment-id',
      'authorId': 'member-id',
      'type': 'CORRECTION',
      'content': 'I am agree with you.',
      'correctedContent': 'I agree with you.',
      'replyTo': 'original-id',
      'createdAt': '2026-12-15T10:30:00Z',
      'pinnedAt': '2026-12-15T10:31:00Z',
      'tip': 'Use the simple present here.',
      'mentions': [
        {
          'userId': 'another-id',
          'offset': 0,
          'length': 5,
          'username': 'nora',
          'displayName': 'Nora',
        },
      ],
      'width': 240,
      'height': 160,
      'correctionStatus': 'PENDING',
      'correctionForAuthorId': 'learner-id',
    });

    expect(message.type, 'CORRECTION');
    expect(message.correctedContent, 'I agree with you.');
    expect(message.replyTo, 'original-id');
    expect(message.pinned, isTrue);
    expect(message.tip, 'Use the simple present here.');
    expect(message.mentions.single.offset, 0);
    expect(message.correctionForAuthorId, 'learner-id');
    expect(message.width, 240);
    expect(message.height, 160);
  });

  test('GIF parser keeps only approved HTTPS KLIPY renditions', () {
    final items = RoomGifSearch.parseRoomGifs({
      'data': [
        {
          'id': 'safe',
          'title': 'Hello',
          'file': {
            'sm': {
              'jpg': {'url': 'https://static.klipy.com/still.jpg'},
              'webp': {
                'url': 'https://static.klipy.com/small.webp',
                'width': 160,
                'height': 120,
              },
            },
            'md': {
              'gif': {
                'url': 'https://static.klipy.com/full.gif',
                'width': 320,
                'height': 240,
              },
            },
          },
        },
        {
          'id': 'unsafe',
          'file': {
            'sm': {
              'gif': {'url': 'https://not-klipy.example/bad.gif'},
            },
          },
        },
        {
          'id': 'insecure',
          'file': {
            'sm': {
              'gif': {'url': 'http://static.klipy.com/bad.gif'},
            },
          },
        },
      ],
    });

    expect(items, hasLength(1));
    expect(items.single.id, 'safe');
    expect(items.single.previewUrl, 'https://static.klipy.com/small.webp');
    expect(items.single.stillUrl, 'https://static.klipy.com/still.jpg');
    expect(items.single.url, 'https://static.klipy.com/full.gif');
    expect(items.single.width, 320);
    expect(items.single.height, 240);
  });

  test(
    'GIF search debounces at the caller and sends safe provider options',
    () async {
      late http.Request captured;
      final search = RoomGifSearch(
        client: MockClient((request) async {
          captured = request;
          return http.Response(jsonEncode({'data': []}), 200);
        }),
        apiKey: 'public-key',
      );
      addTearDown(search.client.close);

      await search.search(
        'language exchange',
        customerId: 'member-id',
        locale: RoomGifSearch.localeForLanguage('ja'),
      );

      expect(captured.url.host, 'api.klipy.com');
      expect(captured.url.path, '/api/v1/public-key/gifs/search');
      expect(captured.url.queryParameters, {
        'per_page': '32',
        'content_filter': 'medium',
        'q': 'language exchange',
        'customer_id': 'member-id',
        'locale': 'jp',
      });
    },
  );
}
