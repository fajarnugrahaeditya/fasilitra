import '../../../core/network/api_client.dart';
import 'models/organization.dart';

class OrganizationRepository {
  Future<List<Organization>> getOrganizations() async {
    final response = await ApiClient.dio.get('/organizations');

    final responseData = Map<String, dynamic>.from(response.data as Map);

    final organizations = responseData['data'] as List<dynamic>;

    return organizations.map((item) {
      return Organization.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  Future<Organization> getOrganization(int id) async {
    final response = await ApiClient.dio.get('/organizations/$id');

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return Organization.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }

  Future<Organization> createOrganization({
    required String name,
    required String type,
    String? description,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations',
      data: {'name': name, 'type': type, 'description': description},
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);

    return Organization.fromJson(
      Map<String, dynamic>.from(responseData['data'] as Map),
    );
  }
}
