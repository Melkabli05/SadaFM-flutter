/// Deterministic portrait URLs for demo/preview personas.
/// `PersonAvatar` automatically falls back to colored initials when offline.
const demoAvatarUrls = <String, String>{
  'Chadia': 'https://i.pravatar.cc/150?img=47',
  'Nora': 'https://i.pravatar.cc/150?img=44',
  'Jilali': 'https://i.pravatar.cc/150?img=12',
  'Adam': 'https://i.pravatar.cc/150?img=15',
  'Imane': 'https://i.pravatar.cc/150?img=32',
  'Omar': 'https://i.pravatar.cc/150?img=59',
  'Sarah': 'https://i.pravatar.cc/150?img=23',
  'Lina': 'https://i.pravatar.cc/150?img=29',
  'Negan': 'https://i.pravatar.cc/150?img=68',
};

String? demoAvatarFor(String? name) =>
    name == null ? null : demoAvatarUrls[name];
