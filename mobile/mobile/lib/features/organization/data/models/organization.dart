class Organization {
  final int id;
  final String name;
  final String slug;
  final String type;
  final String? description;
  final String? logoPath;
  final String role;
  final bool isOwner;
  final String? joinedAt;

  const Organization({
    required this.id,
    required this.name,
    required this.slug,
    required this.type,
    this.description,
    this.logoPath,
    required this.role,
    required this.isOwner,
    this.joinedAt,
  });

  factory Organization.fromJson(Map<String, dynamic> json) {
    return Organization(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      description: json['description'] as String?,
      logoPath: json['logo_path'] as String?,
      role: json['role'] as String? ?? '',
      isOwner: json['is_owner'] as bool? ?? false,
      joinedAt: json['joined_at'] as String?,
    );
  }
}
