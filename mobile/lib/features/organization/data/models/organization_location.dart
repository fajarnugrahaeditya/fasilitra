class OrganizationLocation {
  final int id;
  final int organizationId;
  final int? parentId;
  final String name;
  final String? description;
  final bool isActive;
  final String? parentName;

  const OrganizationLocation({
    required this.id,
    required this.organizationId,
    this.parentId,
    required this.name,
    this.description,
    required this.isActive,
    this.parentName,
  });

  factory OrganizationLocation.fromJson(Map<String, dynamic> json) {
    final parentData = json['parent'];
    final description = json['description'];

    return OrganizationLocation(
      id: (json['id'] as num).toInt(),
      organizationId: (json['organization_id'] as num).toInt(),
      parentId: (json['parent_id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      description: description as String?,
      isActive: json['is_active'] as bool? ?? true,
      parentName: parentData is Map
          ? parentData['name'] as String?
          : null,
    );
  }
}