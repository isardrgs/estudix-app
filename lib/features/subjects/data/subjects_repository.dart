import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'subject_model.dart';

class MaterialUploadResult {
  const MaterialUploadResult({
    required this.materialId,
    required this.status,
  });

  final String materialId;
  final String status;

  factory MaterialUploadResult.fromJson(Map<String, dynamic> json) {
    return MaterialUploadResult(
      materialId: json['material_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'processed',
    );
  }
}

class GenerationResult {
  const GenerationResult({
    required this.quizId,
    required this.lessonIds,
    required this.flashcardIds,
    required this.questionsCount,
  });

  final String quizId;
  final List<String> lessonIds;
  final List<String> flashcardIds;
  final int questionsCount;

  factory GenerationResult.fromJson(Map<String, dynamic> json) {
    return GenerationResult(
      quizId: json['quiz_id']?.toString() ?? '',
      lessonIds: (json['lesson_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      flashcardIds: (json['flashcard_ids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      questionsCount: (json['questions_count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Repositório de Matérias, Materiais e Geração com IA via FastAPI.
class SubjectsRepository {
  SubjectsRepository(this._api);

  final ApiClient _api;

  Future<List<SubjectModel>> fetchSubjects() async {
    final res = await _api.get<List<dynamic>>('/subjects');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(SubjectModel.fromJson)
        .toList();
  }

  Future<SubjectModel> createSubject({
    required String name,
    String? color,
    String? icon,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'color': ?color,
      'icon': ?icon,
    };
    final res = await _api.post<Map<String, dynamic>>(
      '/subjects',
      data: payload,
    );
    return SubjectModel.fromJson(res.data ?? const {});
  }

  Future<SubjectModel> toggleFavorite(
    String subjectId, {
    bool? isFavorite,
  }) async {
    final res = await _api.patch<Map<String, dynamic>>(
      '/subjects/$subjectId/favorite',
      data: isFavorite == null ? null : {'is_favorite': isFavorite},
    );
    return SubjectModel.fromJson(res.data ?? const {});
  }

  Future<void> deleteSubject(String subjectId) async {
    await _api.delete<void>('/subjects/$subjectId');
  }

  Future<MaterialUploadResult> uploadMaterial(
    String subjectId,
    PlatformFile file, {
    ProgressCallback? onSendProgress,
  }) async {
    final MultipartFile multipart;
    final path = file.path;
    if (path != null && path.isNotEmpty) {
      multipart = await MultipartFile.fromFile(
        path,
        filename: file.name,
      );
    } else {
      final bytes = await file.readAsBytes();
      multipart = MultipartFile.fromBytes(
        bytes,
        filename: file.name,
      );
    }

    final formData = FormData.fromMap({'file': multipart});
    final res = await _api.dio.post<Map<String, dynamic>>(
      '/subjects/$subjectId/materials',
      data: formData,
      onSendProgress: onSendProgress,
      options: Options(contentType: 'multipart/form-data'),
    );
    return MaterialUploadResult.fromJson(res.data ?? const {});
  }

  Future<GenerationResult> generateFromMaterial(
    String materialId, {
    CancelToken? cancelToken,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/materials/$materialId/generate',
      options: Options(receiveTimeout: const Duration(minutes: 3)),
      cancelToken: cancelToken,
    );
    return GenerationResult.fromJson(res.data ?? const {});
  }

  Future<GenerationResult> generateFromTopic(
    String subjectId,
    String topic, {
    CancelToken? cancelToken,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      '/subjects/$subjectId/generate-from-topic',
      data: {'topic': topic.trim()},
      options: Options(receiveTimeout: const Duration(minutes: 3)),
      cancelToken: cancelToken,
    );
    return GenerationResult.fromJson(res.data ?? const {});
  }
}

final subjectsRepositoryProvider = Provider<SubjectsRepository>(
  (_) => SubjectsRepository(ApiClient.instance),
);

/// Notifier reativo da lista de matérias do aluno (Riverpod).
class SubjectsNotifier extends AsyncNotifier<List<SubjectModel>> {
  @override
  Future<List<SubjectModel>> build() {
    return ref.read(subjectsRepositoryProvider).fetchSubjects();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(subjectsRepositoryProvider).fetchSubjects(),
    );
  }

  Future<SubjectModel> createSubject({
    required String name,
    String? color,
    String? icon,
  }) async {
    final created = await ref.read(subjectsRepositoryProvider).createSubject(
          name: name,
          color: color,
          icon: icon,
        );
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(_sortSubjects([...current, created]));
    } else {
      ref.invalidateSelf();
    }
    return created;
  }

  Future<void> toggleFavorite(SubjectModel subject) async {
    final previous = state.asData?.value;
    final nextValue = !subject.isFavorite;

    if (previous != null) {
      final optimistic = [
        for (final item in previous)
          if (item.id == subject.id)
            item.copyWith(isFavorite: nextValue)
          else
            item,
      ];
      state = AsyncData(_sortSubjects(optimistic));
    }

    try {
      final updated = await ref
          .read(subjectsRepositoryProvider)
          .toggleFavorite(subject.id, isFavorite: nextValue);
      final current = state.asData?.value;
      if (current != null) {
        final merged = [
          for (final item in current)
            if (item.id == updated.id) updated else item,
        ];
        state = AsyncData(_sortSubjects(merged));
      }
    } catch (e) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  Future<void> deleteSubject(String subjectId) async {
    final previous = state.asData?.value;
    if (previous != null) {
      state = AsyncData([
        for (final item in previous)
          if (item.id != subjectId) item,
      ]);
    }

    try {
      await ref.read(subjectsRepositoryProvider).deleteSubject(subjectId);
    } catch (e) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  List<SubjectModel> _sortSubjects(List<SubjectModel> list) {
    final copy = [...list];
    copy.sort((a, b) {
      if (a.isFavorite != b.isFavorite) {
        return a.isFavorite ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return copy;
  }
}

final subjectsProvider =
    AsyncNotifierProvider<SubjectsNotifier, List<SubjectModel>>(
  SubjectsNotifier.new,
);

final subjectByIdProvider = Provider.family<SubjectModel?, String>((ref, id) {
  final list = ref.watch(subjectsProvider).asData?.value;
  if (list == null) return null;
  for (final s in list) {
    if (s.id == id) return s;
  }
  return null;
});
