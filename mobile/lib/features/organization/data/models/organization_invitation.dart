class OrganizationInvitation {
  final int id;
  final String? code;
  final String role;
  final int maxUses;
  final int usedCount;
  final String expiresAt;
  final String? revokedAt;
  final String status;
  final String? createdAt;

  const OrganizationInvitation({
    required this.id,
    this.code,
    required this.role,
    required this.maxUses,
    required this.usedCount,
    required this.expiresAt,
    this.revokedAt,
    required this.status,
    this.createdAt,
  });

  factory OrganizationInvitation.fromJson(Map<String, dynamic> json) {
    return OrganizationInvitation(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String?,
      role: json['role'] as String? ?? '',
      maxUses: (json['max_uses'] as num?)?.toInt() ?? 1,
      usedCount: (json['used_count'] as num?)?.toInt() ?? 0,
      expiresAt: json['expires_at']?.toString() ?? '',
      revokedAt: json['revoked_at']?.toString(),
      status: json['status'] as String? ?? 'active',
      createdAt: json['created_at']?.toString(),
    );
  }
}

class OrganizationJoinResult {
  final int organizationId;
  final String organizationName;
  final String role;

  const OrganizationJoinResult({
    required this.organizationId,
    required this.organizationName,
    required this.role,
  });

  factory OrganizationJoinResult.fromJson(Map<String, dynamic> json) {
    final organization = Map<String, dynamic>.from(json['organization'] as Map);
    final membership = Map<String, dynamic>.from(json['membership'] as Map);

    return OrganizationJoinResult(
      organizationId: (organization['id'] as num).toInt(),
      organizationName: organization['name'] as String? ?? '',
      role: membership['role'] as String? ?? '',
    );
  }
}
