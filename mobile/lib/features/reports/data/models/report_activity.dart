import 'dart:convert';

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

  static String? _toSafeString(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;

    if (value is num || value is bool) {
      return value.toString();
    }

    if (value is Map || value is List) {
      return jsonEncode(value);
    }

    return value.toString();
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  factory ReportActivity.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];

    String? actorName;

    if (actor is Map) {
      final user = actor['user'];

      if (user is Map) {
        actorName = _toSafeString(user['name']);
      }
    }

    return ReportActivity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      reportId: (json['report_id'] as num?)?.toInt() ?? 0,
      actorMemberId:
          (json['actor_member_id'] as num?)?.toInt(),
      activityType:
          _toSafeString(json['activity_type']) ?? '',
      oldValue: _toSafeString(json['old_value']),
      newValue: _toSafeString(json['new_value']),
      note: _toSafeString(json['note']),
      createdAt: _toDateTime(json['created_at']),
      actorName: actorName,
    );
  }
}
