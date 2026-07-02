class AnnouncementModel {
  final int? id;
  final String title;
  final String message;
  final int? senderId;
  final DateTime? createdAt;
  final String targetRole;

  const AnnouncementModel({
    this.id,
    required this.title,
    required this.message,
    this.senderId,
    this.createdAt,
    this.targetRole = 'all',
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: json['announcement_id'] != null ? int.tryParse(json['announcement_id'].toString()) : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? json['content'] ?? '').toString(),
      senderId: json['created_by'] != null ? int.tryParse(json['created_by'].toString()) : (json['senderId'] != null ? int.tryParse(json['senderId'].toString()) : null),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
      targetRole: (json['targetRole'] ?? json['target_role'] ?? 'all').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'announcement_id': id,
      'title': title,
      'content': message,
      if (senderId != null) 'created_by': senderId,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      'target_role': targetRole,
    };
  }
}
