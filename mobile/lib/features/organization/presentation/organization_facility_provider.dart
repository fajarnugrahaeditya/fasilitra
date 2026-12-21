import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/facility_category.dart';
import '../data/models/organization_facility.dart';
import '../data/organization_facility_repository.dart';

final organizationFacilityRepositoryProvider =
    Provider<OrganizationFacilityRepository>((ref) {
      return OrganizationFacilityRepository();
    });

final facilityCategoryListProvider =
    FutureProvider.family<List<FacilityCategory>, int>((ref, organizationId) {
      return ref
          .watch(organizationFacilityRepositoryProvider)
          .getCategories(organizationId);
    });

final organizationFacilityListProvider =
    FutureProvider.family<List<OrganizationFacility>, int>((
      ref,
      organizationId,
    ) {
      return ref
          .watch(organizationFacilityRepositoryProvider)
          .getFacilities(organizationId);
    });
