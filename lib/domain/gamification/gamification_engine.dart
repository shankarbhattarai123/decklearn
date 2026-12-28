import '../models/models.dart';

enum TopicCrown { none, bronze, silver, gold }

class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.title,
    required this.progress,
    required this.target,
    required this.xpReward,
  });

  final String id;
  final String title;
  final int progress;
  final int target;
  final int xpReward;

  bool get completed => progress >= target;
  double get fraction => target == 0 ? 0.0 : (progress / target).clamp(0.0, 1.0);
}

class GamificationSummary {
  const GamificationSummary({
    required this.totalXp,
    required this.level,
    required this.levelTitle,
    required this.xpInCurrentLevel,
    required this.xpForNextLevel,
    required this.dailyQuests,
    required this.completedQuestsCount,
  });

  final int totalXp;
  final int level;
  final String levelTitle;
  final int xpInCurrentLevel;
  final int xpForNextLevel;
  final List<DailyQuest> dailyQuests;
  final int completedQuestsCount;

  double get levelProgress => xpForNextLevel == 0
      ? 0.0
      : (xpInCurrentLevel / xpForNextLevel).clamp(0.0, 1.0);
}

/// Pure-Dart engine computing XP, levels, daily quests, and topic crowns.
class GamificationEngine {
  const GamificationEngine();

  static const int xpPerReview = 10;
  static const int xpPerNewWord = 15;
  static const int xpPerQuizOrGame = 40;
  static const int xpPerLevel = 250;

  /// Computes XP, level, and today's 3 daily quests from persisted stats.
  GamificationSummary compute({
    required List<DailyStats> allDailyStats,
    required List<QuizSession> allQuizSessions,
    required String todayDateKey,
  }) {
    var totalReviews = 0;
    var totalNew = 0;
    var totalQuizzes = 0;
    DailyStats? today;

    for (final d in allDailyStats) {
      totalReviews += d.reviewsDone;
      totalNew += d.newLearned;
      totalQuizzes += d.quizzesTaken;
      if (d.date == todayDateKey) {
        today = d;
      }
    }

    // Include mini-game sessions recorded in quiz_sessions.
    final gameSessionCount = allQuizSessions
        .where((s) => _gameModes.contains(s.type))
        .length;
    final todayGameCount = allQuizSessions.where((s) {
      final key = _dateKey(s.startedAt);
      return key == todayDateKey && _gameModes.contains(s.type);
    }).length;
    final todayGameCorrect = allQuizSessions.where((s) {
      final key = _dateKey(s.startedAt);
      return key == todayDateKey && _gameModes.contains(s.type);
    }).fold<int>(0, (sum, s) => sum + s.correctAnswers);

    final todayReviews = (today?.reviewsDone ?? 0) + todayGameCorrect;
    final todayQuizzesAndGames = (today?.quizzesTaken ?? 0) + todayGameCount;
    final todayCorrect = (today?.correct ?? 0) + todayGameCorrect;

    final quests = <DailyQuest>[
      DailyQuest(
        id: 'review_10',
        title: 'Review 10 words',
        progress: todayReviews,
        target: 10,
        xpReward: 50,
      ),
      DailyQuest(
        id: 'play_1',
        title: 'Complete 1 Quiz or Mini-Game',
        progress: todayQuizzesAndGames,
        target: 1,
        xpReward: 60,
      ),
      DailyQuest(
        id: 'correct_8',
        title: 'Get 8 correct answers',
        progress: todayCorrect,
        target: 8,
        xpReward: 50,
      ),
    ];

    final completedCount = quests.where((q) => q.completed).length;
    final questBonusXp = quests
        .where((q) => q.completed)
        .fold<int>(0, (sum, q) => sum + q.xpReward);

    final totalXp = (totalReviews * xpPerReview) +
        (totalNew * xpPerNewWord) +
        ((totalQuizzes + gameSessionCount) * xpPerQuizOrGame) +
        questBonusXp;

    final level = (totalXp ~/ xpPerLevel) + 1;
    final xpInLevel = totalXp % xpPerLevel;

    return GamificationSummary(
      totalXp: totalXp,
      level: level,
      levelTitle: titleForLevel(level),
      xpInCurrentLevel: xpInLevel,
      xpForNextLevel: xpPerLevel,
      dailyQuests: quests,
      completedQuestsCount: completedCount,
    );
  }

  /// Determines the mastery crown for a topic from its learned/mature counts.
  TopicCrown crownForTopic({
    required int totalItems,
    required int learnedCount,
    required int matureCount,
  }) {
    if (totalItems <= 0) return TopicCrown.none;
    final learnedRatio = learnedCount / totalItems;
    final matureRatio = matureCount / totalItems;
    if (learnedRatio >= 0.90 || (learnedRatio >= 0.80 && matureRatio >= 0.40)) {
      return TopicCrown.gold;
    }
    if (learnedRatio >= 0.50) return TopicCrown.silver;
    if (learnedRatio >= 0.15 || learnedCount >= 5) return TopicCrown.bronze;
    return TopicCrown.none;
  }

  static String titleForLevel(int level) {
    if (level >= 15) return 'A1 Master';
    if (level >= 10) return 'German Pro';
    if (level >= 7) return 'Sentence Architect';
    if (level >= 4) return 'Word Explorer';
    if (level >= 2) return 'Rising Learner';
    return 'A1 Starter';
  }

  static String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static const Set<String> _gameModes = {
    'sentenceBuilder',
    'matchPairs',
    'articleRush',
    'fillBlank',
    'listenPick',
    'shadowing',
    'grammarQuiz',
  };
}
