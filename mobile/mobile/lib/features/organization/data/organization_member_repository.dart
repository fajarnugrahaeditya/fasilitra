import '../../../core/network/api_client.dart';
import 'models/organization_member.dart';

class OrganizationMemberRepository {
  Future<List<OrganizationMember>> getMembers(int organizationId) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/members',
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);
    final members = responseData['data'] as List<dynamic>;

    return members.map((item) {
      return OrganizationMember.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<OrganizationMember> updateMemberRole({
    required int organizationId,
    required int memberId,
    required String role,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/members/$memberId',
      data: {'role': role},
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return OrganizationMember.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }

  Future<OrganizationMember> updateMemberStatus({
    required int organizationId,
    required int memberId,
    required String status,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/members/$memberId/status',
      data: {'status': status},
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return OrganizationMember.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }
}
