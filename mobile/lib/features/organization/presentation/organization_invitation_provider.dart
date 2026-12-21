import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization_invitation.dart';
import '../data/organization_invitation_repository.dart';

final organizationInvitationRepositoryProvider =
    Provider<OrganizationInvitationRepository>((ref) {
      return OrganizationInvitationRepository();
    });

final organizationInvitationListProvider =
    FutureProvider.family<List<OrganizationInvitation>, int>((
      ref,
      organizationId,
    ) {
      final repository = ref.watch(organizationInvitationRepositoryProvider);

      return repository.getInvitations(organizationId);
    });
