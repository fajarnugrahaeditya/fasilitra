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

  static String? _relatedUserName(dynamic relation) {
    if (relation is! Map) return null;

    final user = relation['user'];
    if (user is Map) {
      return user['name'] as String?;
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
      id: (json['id'] as num).toInt(),
      organizationId: (json['organization_id'] as num).toInt(),
      createdByMemberId:
          (json['created_by_member_id'] as num?)?.toInt() ?? 0,
      assignedToMemberId:
          (json['assigned_to_member_id'] as num?)?.toInt(),
      facilityId: (json['facility_id'] as num?)?.toInt(),
      categoryId: (json['category_id'] as num).toInt(),
      locationId: (json['location_id'] as num?)?.toInt(),
      reportNumber: json['report_number'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String? ?? 'pending',
      rejectionReason: json['rejection_reason'] as String?,
      reopenReason: json['reopen_reason'] as String?,
      reopenCount: (json['reopen_count'] as num?)?.toInt() ?? 0,
      completedAt: DateTime.tryParse(
        json['completed_at'] as String? ?? '',
      ),
      reopenedAt: DateTime.tryParse(
        json['reopened_at'] as String? ?? '',
      ),
      createdAt: DateTime.tryParse(
        json['created_at'] as String? ?? '',
      ),
      categoryName: category is Map
          ? category['name'] as String?
          : null,
      facilityName: facility is Map
          ? facility['name'] as String?
          : null,
      locationName: location is Map
          ? location['name'] as String?
          : null,
      creatorName: _relatedUserName(json['creator']),
      assignedToName: _relatedUserName(json['assigned_to']),
      attachments: attachmentData is List
          ? attachmentData
              .map(
                (item) => ReportAttachment.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
          : const [],
      activities: activityData is List
          ? activityData
              .map(
                (item) => ReportActivity.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
          : const [],
    );
  }
}
