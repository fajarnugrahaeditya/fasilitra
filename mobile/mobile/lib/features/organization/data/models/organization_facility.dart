class OrganizationFacility {
  final int id;
  final int organizationId;
  final int categoryId;
  final int? locationId;
  final String code;
  final String name;
  final String? description;
  final String condition;
  final bool isActive;
  final String? categoryName;
  final String? locationName;

  const OrganizationFacility({
    required this.id,
    required this.organizationId,
    required this.categoryId,
    this.locationId,
    required this.code,
    required this.name,
    this.description,
    required this.condition,
    required this.isActive,
    this.categoryName,
    this.locationName,
  });

  factory OrganizationFacility.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final location = json['location'];

    return OrganizationFacility(
      id: (json['id'] as num).toInt(),
      organizationId: (json['organization_id'] as num).toInt(),
      categoryId: (json['facility_category_id'] as num).toInt(),
      locationId: (json['location_id'] as num?)?.toInt(),
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      condition: json['condition'] as String? ?? 'good',
      isActive: json['is_active'] as bool? ?? true,
      categoryName: category is Map ? category['name'] as String? : null,
      locationName: location is Map ? location['name'] as String? : null,
    );
  }
}
