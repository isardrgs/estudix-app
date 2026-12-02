/// Aula gerada pela IA e persistida no backend.
class LessonModel {
  const LessonModel({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.content,
    this.durationMinutes,
    this.position = 0,
    this.completed = false,
  });

  final String id;
  final String subjectId;
  final String title;
  final String content;
  final int? durationMinutes;
  final int position;
  final bool completed;

  LessonModel copyWith({
    String? title,
    String? content,
    int? durationMinutes,
    int? position,
    bool? completed,
  }) =>
      LessonModel(
        id: id,
        subjectId: subjectId,
        title: title ?? this.title,
        content: content ?? this.content,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        position: position ?? this.position,
        completed: completed ?? this.completed,
      );

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: json['id']?.toString() ?? '',
      subjectId: json['subject_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Aula',
      content: json['content']?.toString() ?? '',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
      position: (json['position'] as num?)?.toInt() ?? 0,
      completed: json['completed'] == true,
    );
  }
}
