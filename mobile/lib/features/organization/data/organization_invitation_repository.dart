import '../../../core/network/api_client.dart';
import 'models/organization_invitation.dart';

class OrganizationInvitationRepository {
  Future<List<OrganizationInvitation>> getInvitations(
    int organizationId,
  ) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/invitations',
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);
    final invitations = responseData['data'] as List<dynamic>;

    return invitations.map((item) {
      return OrganizationInvitation.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<void> revokeInvitation({
    required int organizationId,
    required int invitationId,
  }) async {
    await ApiClient.dio.delete(
      '/organizations/$organizationId/invitations/$invitationId',
    );
  }

  Future<OrganizationInvitation> createInvitation({
    required int organizationId,
    required String role,
    required int maxUses,
    required DateTime expiresAt,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/invitations',
      data: {
        'role': role,
        'max_uses': maxUses,
        'expires_at': expiresAt.toIso8601String(),
      },
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return OrganizationInvitation.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }

  Future<OrganizationJoinResult> joinOrganization(String code) async {
    final response = await ApiClient.dio.post(
      '/organization-invitations/join',
      data: {'code': code.trim().toUpperCase()},
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return OrganizationJoinResult.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }
}
