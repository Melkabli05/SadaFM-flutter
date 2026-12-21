import 'package:sadafm_mobile/features/rooms/data/demo_rooms.dart';
import 'package:sadafm_mobile/features/rooms/models/room.dart';
import 'package:sadafm_mobile/features/people/models/person.dart';

const demoPeople = [
  Person('chadia', 'Chadia', 'fr'),
  Person('negan', 'Negan', 'ar'),
  Person('imane', 'Imane', 'ar'),
  Person('adam', 'Adam', 'en'),
  Person('nora', 'Nora', 'fr'),
  Person('omar', 'Omar', 'en'),
  Person('sarah', 'Sarah', 'en'),
  Person('lina', 'Lina', 'es'),
];

typedef DemoPersonMeta = ({String learning, String bio, String? liveRoomId});

const demoPersonMeta = <String, DemoPersonMeta>{
  'chadia': (
    learning: 'en',
    bio: 'Everyday conversation & travel idioms',
    liveRoomId: 'english',
  ),
  'negan': (
    learning: 'fr',
    bio: 'Books · happy to swap Arabic & French tips',
    liveRoomId: null,
  ),
  'imane': (
    learning: 'en',
    bio: 'Pronunciation & slow shadowing partner',
    liveRoomId: null,
  ),
  'adam': (
    learning: 'fr',
    bio: 'Coffee, cinema, and casual evening chats',
    liveRoomId: null,
  ),
  'nora': (
    learning: 'ar',
    bio: 'Teaching French · learning Moroccan Darija',
    liveRoomId: null,
  ),
  'omar': (
    learning: 'es',
    bio: 'Travel stories & food swaps every week',
    liveRoomId: 'full-stage',
  ),
  'sarah': (
    learning: 'ar',
    bio: 'Short stories, music, and friendly corrections',
    liveRoomId: null,
  ),
  'lina': (
    learning: 'en',
    bio: 'Charlas relajadas sobre comida y cultura',
    liveRoomId: null,
  ),
};

DemoRoom? demoPersonLiveRoom(String? roomId) {
  if (roomId == null) return null;
  for (final r in demoRooms) {
    if (r.id == roomId) return r;
  }
  return null;
}
