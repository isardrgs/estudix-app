import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'profile_model.dart';

/// Repositório de Perfil, Conquistas, Configurações (RNG07/RNG08), LGPD (RNF07) e Ranking.
class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<ProfileModel> fetchProfile() async {
    final res = await _api.get<Map<String, dynamic>>('/profile/me');
    return ProfileModel.fromJson(res.data ?? const {});
  }

  Future<ProfileModel> updateSettings({
    String? name,
    int? dailyGoalMinutes,
    bool? notificationsEnabled,
  }) async {
    final payload = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      'daily_goal_minutes': ?dailyGoalMinutes,
      'notifications_enabled': ?notificationsEnabled,
    };
    final res = await _api.patch<Map<String, dynamic>>(
      '/profile/settings',
      data: payload,
    );
    return ProfileModel.fromJson(res.data ?? const {});
  }

  Future<void> deleteAccount() async {
    await _api.delete<void>('/profile/me');
  }

  Future<RankingModel> fetchRanking({int limit = 50}) async {
    final res = await _api.get<Map<String, dynamic>>(
      '/ranking',
      queryParameters: {'limit': limit},
    );
    return RankingModel.fromJson(res.data ?? const {});
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (_) => ProfileRepository(ApiClient.instance),
);

class ProfileNotifier extends AsyncNotifier<ProfileModel> {
  @override
  Future<ProfileModel> build() {
    return ref.read(profileRepositoryProvider).fetchProfile();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchProfile(),
    );
  }

  Future<ProfileModel> updateSettings({
    String? name,
    int? dailyGoalMinutes,
    bool? notificationsEnabled,
  }) async {
    final updated = await ref.read(profileRepositoryProvider).updateSettings(
          name: name,
          dailyGoalMinutes: dailyGoalMinutes,
          notificationsEnabled: notificationsEnabled,
        );
    state = AsyncData(updated);
    return updated;
  }

  Future<void> deleteAccount() async {
    await ref.read(profileRepositoryProvider).deleteAccount();
  }
}

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, ProfileModel>(ProfileNotifier.new);

final rankingProvider = FutureProvider.autoDispose<RankingModel>((ref) {
  return ref.read(profileRepositoryProvider).fetchRanking();
});
