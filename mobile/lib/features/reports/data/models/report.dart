import 'report_activity.dart';
import 'report_attachment.dart';

class Report {
  final int id;
  final int organizationId;
  final int createdByMemberId;
  final int? assignedToMemberId;
  final int? facilityId;
  final int categoryId;
  final int? locationId;

  final String reportNumber;
  final String title;
  final String description;
  final String priority;
  final String status;

  final String? rejectionReason;
  final String? reopenReason;

  final int reopenCount;

  final DateTime? completedAt;
  final DateTime? reopenedAt;
  final DateTime? createdAt;

  final String? categoryName;
  final String? facilityName;
  final String? locationName;
  final String? creatorName;
  final String? assignedToName;

  final List<ReportAttachment> attachments;
  final List<ReportActivity> activities;

  const Report({
    required this.id,
    required this.organizationId,
    required this.createdByMemberId,
    this.assignedToMemberId,
    this.facilityId,
    required this.categoryId,
    this.locationId,
    required this.reportNumber,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    this.rejectionReason,
    this.reopenReason,
    required this.reopenCount,
    this.completedAt,
    this.reopenedAt,
    this.createdAt,
    this.categoryName,
    this.facilityName,
    this.locationName,
    this.creatorName,
    this.assignedToName,
    this.attachments = const [],
    this.activities = const [],
  });

  static String? _toSafeString(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    return value.toString();
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int? _toNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();

    return int.tryParse(value.toString());
  }

  static String? _relatedUserName(dynamic relation) {
    if (relation is! Map) return null;

    final user = relation['user'];

    if (user is Map) {
      return _toSafeString(user['name']);
    }

    return null;
  }

  factory Report.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final facility = json['facility'];
    final location = json['location'];

    final attachmentData = json['attachments'];
    final activityData = json['activities'];

    return Report(
      id: _toInt(json['id']),
      organizationId: _toInt(json['organization_id']),
      createdByMemberId: _toInt(json['created_by_member_id']),
      assignedToMemberId: _toNullableInt(
        json['assigned_to_member_id'],
      ),
      facilityId: _toNullableInt(json['facility_id']),
      categoryId: _toInt(json['category_id']),
      locationId: _toNullableInt(json['location_id']),

      reportNumber: _toSafeString(json['report_number']) ?? '',
      title: _toSafeString(json['title']) ?? '',
      description: _toSafeString(json['description']) ?? '',
      priority: _toSafeString(json['priority']) ?? 'medium',
      status: _toSafeString(json['status']) ?? 'pending',

      rejectionReason: _toSafeString(json['rejection_reason']),
      reopenReason: _toSafeString(json['reopen_reason']),

      reopenCount: _toInt(json['reopen_count']),

      completedAt: _toDateTime(json['completed_at']),
      reopenedAt: _toDateTime(json['reopened_at']),
      createdAt: _toDateTime(json['created_at']),

      categoryName: category is Map
          ? _toSafeString(category['name'])
          : null,

      facilityName: facility is Map
          ? _toSafeString(facility['name'])
          : null,

      locationName: location is Map
          ? _toSafeString(location['name'])
          : null,

      creatorName: _relatedUserName(json['creator']),
      assignedToName: _relatedUserName(json['assigned_to']),

      attachments: attachmentData is List
          ? attachmentData
              .whereType<Map>()
              .map(
                (item) => ReportAttachment.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],

      activities: activityData is List
          ? activityData
              .whereType<Map>()
              .map(
                (item) => ReportActivity.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
    );
  }
}
