import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization.dart';
import '../data/organization_repository.dart';

final organizationRepositoryProvider = Provider<OrganizationRepository>((ref) {
  return OrganizationRepository();
});

final organizationControllerProvider =
    StateNotifierProvider<
      OrganizationController,
      AsyncValue<List<Organization>>
    >((ref) {
      final repository = ref.watch(organizationRepositoryProvider);

      return OrganizationController(repository);
    });

class OrganizationController
    extends StateNotifier<AsyncValue<List<Organization>>> {
  final OrganizationRepository _repository;

  OrganizationController(this._repository) : super(const AsyncLoading());

  Future<void> load() async {
    state = const AsyncLoading();

    try {
      final organizations = await _repository.getOrganizations();
      state = AsyncData(organizations);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }
}

final organizationDetailProvider = FutureProvider.family<Organization, int>((
  ref,
  id,
) {
  final repository = ref.watch(organizationRepositoryProvider);

  return repository.getOrganization(id);
});
