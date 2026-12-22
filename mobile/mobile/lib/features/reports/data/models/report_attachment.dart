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

  factory ReportAttachment.fromJson(Map<String, dynamic> json) {
    return ReportAttachment(
      id: (json['id'] as num).toInt(),
      organizationId: (json['organization_id'] as num?)?.toInt() ?? 0,
      reportId: (json['report_id'] as num?)?.toInt() ?? 0,
      uploadedByMemberId:
          (json['uploaded_by_member_id'] as num?)?.toInt() ?? 0,
      attachmentType: json['attachment_type'] as String? ?? '',
      filePath: json['file_path'] as String? ?? '',
      originalName: json['original_name'] as String? ?? '',
      mimeType: json['mime_type'] as String? ?? '',
      fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
