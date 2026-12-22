class ReportAttachment {
  final int id;
  final int organizationId;
  final int reportId;
  final int uploadedByMemberId;
  final String attachmentType;
  final String filePath;
  final String originalName;
  final String mimeType;
  final int fileSize;
  final DateTime? createdAt;

  const ReportAttachment({
    required this.id,
    required this.organizationId,
    required this.reportId,
    required this.uploadedByMemberId,
    required this.attachmentType,
    required this.filePath,
    required this.originalName,
    required this.mimeType,
    required this.fileSize,
    this.createdAt,
  });

  static String _toSafeString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    return value.toString();
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  factory ReportAttachment.fromJson(Map<String, dynamic> json) {
    return ReportAttachment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      organizationId:
          (json['organization_id'] as num?)?.toInt() ?? 0,
      reportId:
          (json['report_id'] as num?)?.toInt() ?? 0,
      uploadedByMemberId:
          (json['uploaded_by_member_id'] as num?)?.toInt() ?? 0,
      attachmentType:
          _toSafeString(json['attachment_type']),
      filePath: _toSafeString(json['file_path']),
      originalName: _toSafeString(json['original_name']),
      mimeType: _toSafeString(json['mime_type']),
      fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
      createdAt: _toDateTime(json['created_at']),
    );
  }

  String get formattedFileSize {
    if (fileSize < 1024) {
      return '$fileSize B';
    }

    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }

    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
