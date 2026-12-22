import '../../../core/network/api_client.dart';
import 'models/facility_category.dart';
import 'models/organization_facility.dart';

class OrganizationFacilityRepository {
  // =========================
  // FACILITY CATEGORIES
  // =========================

  Future<List<FacilityCategory>> getCategories(int organizationId) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/facility-categories',
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return (data['data'] as List<dynamic>).map((item) {
      return FacilityCategory.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  Future<FacilityCategory> createCategory({
    required int organizationId,
    required String name,
    String? description,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/facility-categories',
      data: {'name': name, 'description': description},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return FacilityCategory.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<FacilityCategory> updateCategory({
    required int organizationId,
    required int categoryId,
    required String name,
    String? description,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/facility-categories/$categoryId',
      data: {'name': name, 'description': description},
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return FacilityCategory.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<void> updateCategoryStatus({
    required int organizationId,
    required int categoryId,
    required String status,
  }) async {
    await ApiClient.dio.patch(
      '/organizations/$organizationId/facility-categories/$categoryId/status',
      data: {'status': status},
    );
  }

  // =========================
  // FACILITIES
  // =========================

  Future<List<OrganizationFacility>> getFacilities(
    int organizationId, {
    int? categoryId,
    int? locationId,
    String? condition,
  }) async {
    final response = await ApiClient.dio.get(
      '/organizations/$organizationId/facilities',
      queryParameters: {
        'category_id': ?categoryId,
        'location_id': ?locationId,
        'condition': ?condition,
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return (data['data'] as List<dynamic>).map((item) {
      return OrganizationFacility.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  Future<OrganizationFacility> createFacility({
    required int organizationId,
    required int categoryId,
    int? locationId,
    required String code,
    required String name,
    String? description,
    required String condition,
  }) async {
    final response = await ApiClient.dio.post(
      '/organizations/$organizationId/facilities',
      data: {
        'facility_category_id': categoryId,
        'location_id': locationId,
        'code': code,
        'name': name,
        'description': description,
        'condition': condition,
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return OrganizationFacility.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<OrganizationFacility> updateFacility({
    required int organizationId,
    required int facilityId,
    required int categoryId,
    int? locationId,
    required String code,
    required String name,
    String? description,
    required String condition,
  }) async {
    final response = await ApiClient.dio.patch(
      '/organizations/$organizationId/facilities/$facilityId',
      data: {
        'facility_category_id': categoryId,
        'location_id': locationId,
        'code': code,
        'name': name,
        'description': description,
        'condition': condition,
      },
    );

    final data = Map<String, dynamic>.from(response.data as Map);

    return OrganizationFacility.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<void> updateFacilityStatus({
    required int organizationId,
    required int facilityId,
    required String status,
  }) async {
    await ApiClient.dio.patch(
      '/organizations/$organizationId/facilities/$facilityId/status',
      data: {'status': status},
    );
  }
}
