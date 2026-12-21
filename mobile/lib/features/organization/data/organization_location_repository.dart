import '../../../core/network/api_client.dart';
import 'models/organization_location.dart';

class OrganizationLocationRepository {
  Future<List<OrganizationLocation>> getLocations(int organizationId) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/locations',
    );

    final responseData = Map<String, dynamic>.from(response.data as Map);
    final locations = responseData['data'] as List<dynamic>;

    return locations.map((item) {
      return OrganizationLocation.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<OrganizationLocation> createLocation({
    required int organizationId,
    required String name,
    String? description,
    int? parentId,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/locations',
      data: {'name': name, 'description': description, 'parent_id': parentId},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return OrganizationLocation.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<OrganizationLocation> updateLocation({
    required int organizationId,
    required int locationId,
    required String name,
    String? description,
    int? parentId,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/locations/$locationId',
      data: {'name': name, 'description': description, 'parent_id': parentId},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return OrganizationLocation.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<void> updateLocationStatus({
    required int organizationId,
    required int locationId,
    required String status,
  }) async {
    await ApiClient.dio.patch(
      '/organizations/$organizationId/locations/$locationId/status',
      data: {'status': status},
    );
  }
}
