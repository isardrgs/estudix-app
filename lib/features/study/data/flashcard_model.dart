/// Flashcard com agendamento de repetição espaçada SM-2 (RF04, RNG04).
class FlashcardModel {
  const FlashcardModel({
    required this.id,
    required this.front,
    required this.back,
    this.subjectId,
    this.materialId,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.nextReviewAt = '',
    this.isDue = true,
  });

  final String id;
  final String? subjectId;
  final String? materialId;
  final String front;
  final String back;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final String nextReviewAt;
  final bool isDue;

  factory FlashcardModel.fromJson(Map<String, dynamic> json) {
    return FlashcardModel(
      id: json['id']?.toString() ?? '',
      subjectId: json['subject_id']?.toString(),
      materialId: json['material_id']?.toString(),
      front: json['front']?.toString() ?? '',
      back: json['back']?.toString() ?? '',
      easeFactor: (json['ease_factor'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (json['interval_days'] as num?)?.toInt() ?? 0,
      repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
      nextReviewAt: json['next_review_at']?.toString() ?? '',
      isDue: json['is_due'] != false,
    );
  }
}
