import 'package:sadafm_mobile/features/profile/models/daily_discovery.dart';

class DailyConversationPrompt {
  const DailyConversationPrompt({
    required this.practiceLanguage,
    required this.topicLanguage,
    required this.topic,
    required this.category,
    this.personalized = false,
    this.discoveryCard,
  });

  factory DailyConversationPrompt.fromDiscovery(DailyDiscoveryCard card) =>
      DailyConversationPrompt(
        practiceLanguage: card.language,
        topicLanguage: card.language,
        topic: card.title,
        category: card.category,
        discoveryCard: card,
      );

  final String practiceLanguage;
  final String topicLanguage;
  final String topic;
  final String category;
  final bool personalized;
  final DailyDiscoveryCard? discoveryCard;

  static const _preferenceCategories = <String, String>{
    'MUSIC': 'music',
    'FILM_TV': 'entertainment',
    'BOOKS': 'culture',
    'SPORT': 'hobbies',
    'FOOTBALL': 'hobbies',
    'RUNNING': 'hobbies',
    'COOKING': 'food',
    'TRAVEL': 'travel',
    'TECHNOLOGY': 'technology',
    'SCIENCE': 'technology',
    'HISTORY': 'culture',
    'ART': 'culture',
    'PHOTOGRAPHY': 'culture',
    'GAMING': 'entertainment',
    'BUSINESS': 'career',
    'CAREER': 'career',
    'EDUCATION': 'education',
    'FAMILY': 'friendship',
    'NATURE': 'culture',
    'FASHION': 'culture',
    'COMEDY': 'entertainment',
    'NEWS_POLITICS': 'culture',
    'RELIGION_CULTURE': 'culture',
    'HEALTH_FITNESS': 'hobbies',
    'WORK': 'career',
    'STUDY_EXAMS': 'education',
    'MOVING_ABROAD': 'culture',
    'FAMILY_FRIENDS': 'friendship',
    'CULTURE_MEDIA': 'culture',
    'CONFIDENCE_SPEAKING': 'friendship',
    'JUST_FOR_FUN': 'everyday',
  };

  static const _categories = [
    'everyday',
    'travel',
    'everyday',
    'education',
    'food',
    'music',
    'everyday',
    'entertainment',
    'hobbies',
    'everyday',
    'travel',
    'culture',
    'friendship',
    'everyday',
    'technology',
    'technology',
    'career',
    'career',
    'travel',
    'friendship',
  ];

  static const _topics = <String, List<String>>{
    'en': [
      'What makes a perfect weekend?',
      "What's a place everyone should visit at least once?",
      'What small thing made you smile this week?',
      'If you could learn any skill overnight, what would it be?',
      "What's the best meal you've ever had?",
      'What song can you listen to on repeat?',
      'What would your ideal day look like?',
      'Which film or book would you recommend to everyone?',
      "What's something new you tried recently?",
      'What is your favourite way to relax?',
      'If you could live anywhere for a year, where would you go?',
      "What's a childhood memory you still think about?",
      'What makes a good friend?',
      'What are you looking forward to this month?',
      'What app do you use every day?',
      'How might AI change the way we work?',
      'What do you enjoy about your work or studies?',
      'Is remote work a good fit for everyone?',
      'How do you get around when you travel?',
      'What do you like doing with your friends?',
    ],
    'fr': [
      'À quoi ressemble un week-end parfait ?',
      'Quel lieu faut-il visiter au moins une fois ?',
      "Quelle petite chose t'a fait sourire cette semaine ?",
      'Si tu pouvais apprendre une compétence en une nuit, laquelle ?',
      'Quel est le meilleur repas que tu aies mangé ?',
      'Quelle chanson peux-tu écouter en boucle ?',
      'À quoi ressemblerait ta journée idéale ?',
      'Quel film ou livre recommanderais-tu à tout le monde ?',
      "Qu'as-tu essayé de nouveau récemment ?",
      'Quelle est ta façon préférée de te détendre ?',
      'Si tu pouvais vivre ailleurs un an, où irais-tu ?',
      "Quel souvenir d'enfance te revient souvent ?",
      "Qu'est-ce qui fait un bon ami ?",
      "Qu'attends-tu avec impatience ce mois-ci ?",
      'Quelle appli utilises-tu tous les jours ?',
      'Comment l’IA pourrait-elle changer notre façon de travailler ?',
      'Qu’est-ce qui te plaît dans ton travail ou tes études ?',
      'Le télétravail convient-il à tout le monde ?',
      'Comment te déplaces-tu quand tu voyages ?',
      'Qu’aimes-tu faire avec tes amis ?',
    ],
    'ar': [
      'ما الذي يجعل عطلة نهاية الأسبوع مثالية؟',
      'ما المكان الذي يجب على الجميع زيارته مرة واحدة على الأقل؟',
      'ما الشيء الصغير الذي جعلك تبتسم هذا الأسبوع؟',
      'إذا استطعت تعلم مهارة في ليلة واحدة، فماذا ستختار؟',
      'ما أفضل وجبة تناولتها في حياتك؟',
      'ما الأغنية التي يمكنك سماعها مرارًا؟',
      'كيف يبدو يومك المثالي؟',
      'ما الفيلم أو الكتاب الذي تنصح به الجميع؟',
      'ما الشيء الجديد الذي جرّبته مؤخرًا؟',
      'ما طريقتك المفضلة للاسترخاء؟',
      'إذا استطعت العيش في مكان آخر لمدة عام، أين ستذهب؟',
      'ما ذكرى الطفولة التي ما زلت تتذكرها؟',
      'ما الذي يجعل الصديق صديقًا جيدًا؟',
      'ما الذي تتطلع إليه هذا الشهر؟',
      'ما التطبيق الذي تستخدمه كل يوم؟',
      'كيف يمكن للذكاء الاصطناعي أن يغيّر طريقة عملنا؟',
      'ما الذي يعجبك في عملك أو دراستك؟',
      'هل العمل عن بُعد مناسب للجميع؟',
      'كيف تتنقل عندما تسافر؟',
      'ماذا تحب أن تفعل مع أصدقائك؟',
    ],
  };

  factory DailyConversationPrompt.forLanguage(
    String practiceLanguage, {
    DateTime? now,
    Iterable<String> interests = const [],
    Iterable<String> learningObjectives = const [],
    int rotation = 0,
  }) => suggestionsForLanguage(
    practiceLanguage,
    now: now,
    interests: interests,
    learningObjectives: learningObjectives,
    rotation: rotation,
    count: 1,
  ).single;

  static List<DailyConversationPrompt> suggestionsForLanguage(
    String practiceLanguage, {
    DateTime? now,
    Iterable<String> interests = const [],
    Iterable<String> learningObjectives = const [],
    int rotation = 0,
    int count = 3,
  }) {
    final normalizedLanguage = practiceLanguage
        .toLowerCase()
        .split(RegExp('[-_]'))
        .first;
    final topicLanguage = _topics.containsKey(normalizedLanguage)
        ? normalizedLanguage
        : 'en';
    final date = now ?? DateTime.now();
    final dayIndex =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final topics = _topics[topicLanguage]!;
    final preferredCategories = {
      for (final preference in [...interests, ...learningObjectives])
        ?_preferenceCategories[preference.toUpperCase()],
    };
    final preferredTopics = [
      for (var index = 0; index < topics.length; index++)
        if (preferredCategories.contains(_categories[index])) index,
    ];
    final candidates = preferredTopics.isEmpty
        ? List<int>.generate(topics.length, (index) => index)
        : preferredTopics;
    final size = count.clamp(0, candidates.length).toInt();
    return [
      for (var offset = 0; offset < size; offset++)
        _prompt(
          practiceLanguage: normalizedLanguage,
          topicLanguage: topicLanguage,
          topics: topics,
          topicIndex:
              candidates[_wrap(
                dayIndex + rotation + offset,
                candidates.length,
              )],
          personalized: preferredTopics.isNotEmpty,
        ),
    ];
  }

  static DailyConversationPrompt _prompt({
    required String practiceLanguage,
    required String topicLanguage,
    required List<String> topics,
    required int topicIndex,
    required bool personalized,
  }) => DailyConversationPrompt(
    practiceLanguage: practiceLanguage,
    topicLanguage: topicLanguage,
    topic: topics[topicIndex],
    category: _categories[topicIndex],
    personalized: personalized,
  );

  static int _wrap(int index, int length) =>
      ((index % length) + length) % length;
}
