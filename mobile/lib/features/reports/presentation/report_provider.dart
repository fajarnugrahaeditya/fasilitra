import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/report.dart';
import '../data/models/report_pagination.dart';
import '../data/report_repository.dart';
import '../data/models/report_category.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository();
});
final reportCategoryListProvider =
    FutureProvider.family<List<ReportCategory>, int>((ref, organizationId) {
      return ref.watch(reportRepositoryProvider).getCategories(organizationId);
    });
final reportListProvider =
    StateNotifierProvider.family<ReportListNotifier, ReportListState, int>((
      ref,
      organizationId,
    ) {
      final repository = ref.watch(reportRepositoryProvider);

      return ReportListNotifier(
        repository: repository,
        organizationId: organizationId,
      );
    });

class ReportListState {
  final List<Report> reports;
  final ReportPagination? pagination;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final String? selectedStatus;
  final String? selectedPriority;

  const ReportListState({
    this.reports = const [],
    this.pagination,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
    this.selectedStatus,
    this.selectedPriority,
  });

  ReportListState copyWith({
    List<Report>? reports,
    ReportPagination? pagination,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    String? selectedStatus,
    bool clearStatus = false,
    String? selectedPriority,
    bool clearPriority = false,
  }) {
    return ReportListState(
      reports: reports ?? this.reports,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : error ?? this.error,
      selectedStatus: clearStatus
          ? null
          : selectedStatus ?? this.selectedStatus,
      selectedPriority: clearPriority
          ? null
          : selectedPriority ?? this.selectedPriority,
    );
  }
}

class ReportListNotifier extends StateNotifier<ReportListState> {
  final ReportRepository repository;
  final int organizationId;

  ReportListNotifier({required this.repository, required this.organizationId})
    : super(const ReportListState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );

    try {
      final result = await repository.getReports(
        organizationId: organizationId,
        page: 1,
        status: state.selectedStatus,
        priority: state.selectedPriority,
      );

      state = state.copyWith(
        reports: result.reports,
        pagination: result.pagination,
        isLoading: false,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: error.toString(),
      );
    }
  }

  Future<void> refresh() async {
    await loadInitial();
  }

  Future<void> loadMore() async {
    final pagination = state.pagination;

    if (pagination == null ||
        state.isLoading ||
        state.isLoadingMore ||
        pagination.currentPage >= pagination.lastPage) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final nextPage = pagination.currentPage + 1;

      final result = await repository.getReports(
        organizationId: organizationId,
        page: nextPage,
        status: state.selectedStatus,
        priority: state.selectedPriority,
      );

      state = state.copyWith(
        reports: [...state.reports, ...result.reports],
        pagination: result.pagination,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(isLoadingMore: false, error: error.toString());
    }
  }

  Future<void> setStatus(String? status) async {
    state = ReportListState(
      selectedStatus: status,
      selectedPriority: state.selectedPriority,
    );

    await loadInitial();
  }

  Future<void> setPriority(String? priority) async {
    state = ReportListState(
      selectedStatus: state.selectedStatus,
      selectedPriority: priority,
    );

    await loadInitial();
  }
}
