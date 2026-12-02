/// Modelos de Perfil, Conquistas/Medalhas e Ranking Global.
class AchievementModel {
  const AchievementModel({
    required this.id,
    required this.code,
    required this.name,
    this.description = '',
    this.icon = 'medal',
    this.xpReward = 0,
    this.earned = false,
    this.earnedAt,
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final String icon;
  final int xpReward;
  final bool earned;
  final String? earnedAt;

  factory AchievementModel.fromJson(Map<String, dynamic> json) {
    return AchievementModel(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Conquista',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'medal',
      xpReward: (json['xp_reward'] as num?)?.toInt() ?? 0,
      earned: json['earned'] == true,
      earnedAt: json['earned_at']?.toString(),
    );
  }
}

class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.totalXp = 0,
    this.streakDays = 0,
    this.lastStudyDate,
    this.dailyGoalMinutes = 10,
    this.notificationsEnabled = true,
    this.medalsCount = 0,
    this.achievements = const [],
  });

  final String id;
  final String name;
  final String? avatarUrl;
  final int totalXp;
  final int streakDays;
  final String? lastStudyDate;
  final int dailyGoalMinutes;
  final bool notificationsEnabled;
  final int medalsCount;
  final List<AchievementModel> achievements;

  ProfileModel copyWith({
    String? name,
    int? dailyGoalMinutes,
    bool? notificationsEnabled,
  }) {
    return ProfileModel(
      id: id,
      name: name ?? this.name,
      avatarUrl: avatarUrl,
      totalXp: totalXp,
      streakDays: streakDays,
      lastStudyDate: lastStudyDate,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      medalsCount: medalsCount,
      achievements: achievements,
    );
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final rawAchievements = json['achievements'] as List<dynamic>? ?? const [];
    return ProfileModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString(),
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      streakDays: (json['streak_days'] as num?)?.toInt() ?? 0,
      lastStudyDate: json['last_study_date']?.toString(),
      dailyGoalMinutes: (json['daily_goal_minutes'] as num?)?.toInt() ?? 10,
      notificationsEnabled: json['notifications_enabled'] != false,
      medalsCount: (json['medals_count'] as num?)?.toInt() ?? 0,
      achievements: rawAchievements
          .whereType<Map<String, dynamic>>()
          .map(AchievementModel.fromJson)
          .toList(),
    );
  }
}

class RankingEntryModel {
  const RankingEntryModel({
    required this.position,
    required this.userId,
    required this.name,
    this.avatarUrl,
    this.totalXp = 0,
    this.streakDays = 0,
    this.medalsCount = 0,
    this.isCurrentUser = false,
  });

  final int position;
  final String userId;
  final String name;
  final String? avatarUrl;
  final int totalXp;
  final int streakDays;
  final int medalsCount;
  final bool isCurrentUser;

  factory RankingEntryModel.fromJson(Map<String, dynamic> json) {
    return RankingEntryModel(
      position: (json['position'] as num?)?.toInt() ?? 0,
      userId: json['user_id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Estudante',
      avatarUrl: json['avatar_url']?.toString(),
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      streakDays: (json['streak_days'] as num?)?.toInt() ?? 0,
      medalsCount: (json['medals_count'] as num?)?.toInt() ?? 0,
      isCurrentUser: json['is_current_user'] == true,
    );
  }
}

class RankingModel {
  const RankingModel({
    this.entries = const [],
    this.currentUserPosition,
    this.currentUserXp = 0,
    this.totalUsers = 0,
  });

  final List<RankingEntryModel> entries;
  final int? currentUserPosition;
  final int currentUserXp;
  final int totalUsers;

  factory RankingModel.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'] as List<dynamic>? ?? const [];
    return RankingModel(
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(RankingEntryModel.fromJson)
          .toList(),
      currentUserPosition: (json['current_user_position'] as num?)?.toInt(),
      currentUserXp: (json['current_user_xp'] as num?)?.toInt() ?? 0,
      totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
    );
  }
}
