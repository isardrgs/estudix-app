/// Mensagem do chat com o Mentor Virtual IA (RF11, RNG09).
class MentorMessageModel {
  const MentorMessageModel({
    required this.id,
    required this.subjectId,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String subjectId;
  final String role; // 'user' | 'assistant'
  final String content;
  final String createdAt;

  bool get isUser => role == 'user';
  bool get isAssistant => role != 'user';

  factory MentorMessageModel.fromJson(Map<String, dynamic> json) {
    return MentorMessageModel(
      id: json['id']?.toString() ?? '',
      subjectId: json['subject_id']?.toString() ?? '',
      role: json['role']?.toString() ?? 'assistant',
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}
