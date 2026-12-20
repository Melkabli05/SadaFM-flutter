/// Deterministic bundled portrait avatars for demo/preview personas.
/// Renders instantly offline via `Image.asset`, with colored-initial fallback.
const demoAvatarUrls = <String, String>{
  'Chadia': 'asset:assets/avatars/chadia.jpg',
  'Nora': 'asset:assets/avatars/nora.jpg',
  'Jilali': 'asset:assets/avatars/jilali.jpg',
  'Adam': 'asset:assets/avatars/adam.jpg',
  'Imane': 'asset:assets/avatars/imane.jpg',
  'Omar': 'asset:assets/avatars/omar.jpg',
  'Sarah': 'asset:assets/avatars/sarah.jpg',
  'Lina': 'asset:assets/avatars/lina.jpg',
  'Negan': 'asset:assets/avatars/negan.jpg',
};

String? demoAvatarFor(String? name) =>
    name == null ? null : demoAvatarUrls[name];
