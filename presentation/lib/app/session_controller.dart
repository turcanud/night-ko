import 'package:data/api/night_ko_api_client.dart';
import 'package:domain/organizations/organization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

final sessionControllerProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

final class SessionState {
  const SessionState({
    required this.organizations,
    required this.selectedOrganization,
    required this.isLoading,
    required this.isStale,
    required this.error,
    required this.lastSuccessfulRefresh,
  });

  final List<Organization> organizations;
  final String? selectedOrganization;
  final bool isLoading;
  final bool isStale;
  final String? error;
  final DateTime? lastSuccessfulRefresh;

  SessionState copyWith({
    List<Organization>? organizations,
    String? selectedOrganization,
    bool? isLoading,
    bool? isStale,
    String? error,
    DateTime? lastSuccessfulRefresh,
  }) => SessionState(
    organizations: organizations ?? this.organizations,
    selectedOrganization: selectedOrganization ?? this.selectedOrganization,
    isLoading: isLoading ?? this.isLoading,
    isStale: isStale ?? this.isStale,
    error: error,
    lastSuccessfulRefresh: lastSuccessfulRefresh ?? this.lastSuccessfulRefresh,
  );
}

class SessionController extends Notifier<SessionState> {
  bool _refreshing = false;

  @override
  SessionState build() {
    final cache = ref.read(cacheProvider);
    try {
      final cached = cache.readOrganizations();
      return SessionState(
        organizations: cached?.value ?? const [],
        selectedOrganization: cache.selectedOrganization,
        isLoading: cached == null,
        isStale: cached != null,
        error: null,
        lastSuccessfulRefresh: cached?.savedAt,
      );
    } on FormatException {
      return const SessionState(
        organizations: [],
        selectedOrganization: null,
        isLoading: true,
        isStale: false,
        error: 'Saved organization data could not be read. Refresh to replace it.',
        lastSuccessfulRefresh: null,
      );
    }
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    state = state.copyWith(isLoading: state.organizations.isEmpty, error: null);
    try {
      final organizations = await ref.read(apiProvider).getOrganizations();
      final now = ref.read(clockProvider)().toUtc();
      await ref.read(cacheProvider).writeOrganizations(organizations, now);
      state = state.copyWith(
        organizations: organizations,
        isLoading: false,
        isStale: false,
        lastSuccessfulRefresh: now,
      );
    } on ApiException catch (error) {
      state = state.copyWith(isLoading: false, isStale: state.organizations.isNotEmpty, error: error.message);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> selectOrganization(String slug) async {
    await ref.read(cacheProvider).setSelectedOrganization(slug);
    state = state.copyWith(selectedOrganization: slug);
  }

  /// Back to the organization list; alerts are per device, so they stay.
  Future<void> clearOrganization() async {
    await ref.read(cacheProvider).setSelectedOrganization(null);
    state = SessionState(
      organizations: state.organizations,
      selectedOrganization: null,
      isLoading: false,
      isStale: state.isStale,
      error: null,
      lastSuccessfulRefresh: state.lastSuccessfulRefresh,
    );
    await refresh();
  }
}
