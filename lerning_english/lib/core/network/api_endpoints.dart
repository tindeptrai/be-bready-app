abstract class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://be-bready-app.onrender.com',
  );

  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String me = '/auth/me';

  static const String courses = '/courses';
  static String course(String id) => '/courses/$id';

  static const String decks = '/decks';
  static String deck(String id) => '/decks/$id';
  static String deckCards(String id) => '/decks/$id/cards';

  static const String cards = '/cards';
  static const String cardsBulk = '/cards/bulk';
  static String card(String id) => '/cards/$id';

  static const String reviews = '/reviews';

  static const String studyQueue = '/study/queue';

  static const String settings = '/settings';
  static const String notebook = '/notebook';
  static const String userCards = '/user-cards';
  static String userCard(String cardId) => '/user-cards/$cardId';

  static const String syncPull = '/sync/pull';

  static const String statsToday = '/stats/today';
  static const String statsStreak = '/stats/streak';
  static String statsHeatmap(int year, int month) => '/stats/heatmap?year=$year&month=$month';
  static const String statsLevelDist = '/stats/level-distribution';
}
