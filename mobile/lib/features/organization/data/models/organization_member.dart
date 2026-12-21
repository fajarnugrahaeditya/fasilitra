class OrganizationMember {
  final int id;
  final int userId;
  final String name;
  final String email;
  final String role;
  final bool isOwner;
  final String status;
  final String? joinedAt;

  const OrganizationMember({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.isOwner,
    required this.status,
    this.joinedAt,
  });

  factory OrganizationMember.fromJson(Map<String, dynamic> json) {
    return OrganizationMember(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? '',
      isOwner: json['is_owner'] as bool? ?? false,
      status: json['status'] as String? ?? 'active',
      joinedAt: json['joined_at']?.toString(),
    );
  }
}
