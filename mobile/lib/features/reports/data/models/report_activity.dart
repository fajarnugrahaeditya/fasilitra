class ReportActivity {
  final int id;
  final int reportId;
  final int? actorMemberId;
  final String activityType;
  final String? oldValue;
  final String? newValue;
  final String? note;
  final DateTime? createdAt;
  final String? actorName;

  const ReportActivity({
    required this.id,
    required this.reportId,
    this.actorMemberId,
    required this.activityType,
    this.oldValue,
    this.newValue,
    this.note,
    this.createdAt,
    this.actorName,
  });

  factory ReportActivity.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    String? actorName;

    if (actor is Map) {
      final user = actor['user'];

      if (user is Map) {
        actorName = user['name'] as String?;
      }
    }

    return ReportActivity(
      id: (json['id'] as num).toInt(),
      reportId: (json['report_id'] as num?)?.toInt() ?? 0,
      actorMemberId: (json['actor_member_id'] as num?)?.toInt(),
      activityType: json['activity_type'] as String? ?? '',
      oldValue: json['old_value'] as String?,
      newValue: json['new_value'] as String?,
      note: json['note'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      actorName: actorName,
    );
  }
}
