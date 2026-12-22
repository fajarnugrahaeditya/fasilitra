import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization_location.dart';
import '../data/organization_location_repository.dart';

final organizationLocationRepositoryProvider =
    Provider<OrganizationLocationRepository>((ref) {
      return OrganizationLocationRepository();
    });

final organizationLocationListProvider =
    FutureProvider.family<List<OrganizationLocation>, int>((
      ref,
      organizationId,
    ) {
      final repository = ref.watch(organizationLocationRepositoryProvider);

      return repository.getLocations(organizationId);
    });
