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
  'Salma': 'asset:assets/avatars/salma.jpg',
  'Youssef': 'asset:assets/avatars/youssef.jpg',
  'Meryem': 'asset:assets/avatars/meryem.jpg',
  'Karim': 'asset:assets/avatars/karim.jpg',
  'Rania': 'asset:assets/avatars/rania.jpg',
  'Hamza': 'asset:assets/avatars/hamza.jpg',
  'Amina': 'asset:assets/avatars/amina.jpg',
  'Tarek': 'asset:assets/avatars/tarek.jpg',
  'Zineb': 'asset:assets/avatars/zineb.jpg',
  'Mehdi': 'asset:assets/avatars/mehdi.jpg',
  'Hajar': 'asset:assets/avatars/hajar.jpg',
  'Sofia': 'asset:assets/avatars/sofia.jpg',
  'Bilal': 'asset:assets/avatars/bilal.jpg',
  'Yasmine': 'asset:assets/avatars/yasmine.jpg',
};

String? demoAvatarFor(String? name) =>
    name == null ? null : demoAvatarUrls[name];
