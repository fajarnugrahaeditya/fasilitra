import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization_member.dart';
import '../data/organization_member_repository.dart';

final organizationMemberRepositoryProvider =
    Provider<OrganizationMemberRepository>((ref) {
      return OrganizationMemberRepository();
    });

final organizationMemberListProvider =
    FutureProvider.family<List<OrganizationMember>, int>((ref, organizationId) {
      final repository = ref.watch(organizationMemberRepositoryProvider);

      return repository.getMembers(organizationId);
    });
