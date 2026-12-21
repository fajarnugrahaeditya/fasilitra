class ReportCategory {
  final int id;
  final int organizationId;
  final String name;
  final String? description;
  final bool isActive;

  const ReportCategory({
    required this.id,
    required this.organizationId,
    required this.name,
    this.description,
    required this.isActive,
  });

  factory ReportCategory.fromJson(Map<String, dynamic> json) {
    return ReportCategory(
      id: (json['id'] as num).toInt(),
      organizationId: (json['organization_id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
