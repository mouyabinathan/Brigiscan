import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/flight_record.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/flight_repository.dart';

/// État de l'écran « Mes vols » et de la synchronisation hors ligne (EF-115, EF-121, EF-125).
class HistoryState {
  const HistoryState({
    this.entries = const [],
    this.students = const [],
    this.selectedStudentId,
    this.stats = const FlightStats(),
    this.pendingCount = 0,
    this.isLoading = false,
    this.isSyncing = false,
    this.infoMessage,
    this.errorMessage,
  });

  final List<FlightListEntry> entries;
  final List<StudentSummary> students;
  final String? selectedStudentId;
  final FlightStats stats;
  final int pendingCount;
  final bool isLoading;
  final bool isSyncing;
  final String? infoMessage;
  final String? errorMessage;

  List<FlightListEntry> get filteredEntries {
    final studentId = selectedStudentId;
    if (studentId == null || studentId.isEmpty) return entries;
    return entries.where((e) => e.record.userId == studentId).toList();
  }

  HistoryState copyWith({
    List<FlightListEntry>? entries,
    List<StudentSummary>? students,
    String? selectedStudentId,
    bool clearStudentFilter = false,
    FlightStats? stats,
    int? pendingCount,
    bool? isLoading,
    bool? isSyncing,
    String? infoMessage,
    bool clearInfo = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      entries: entries ?? this.entries,
      students: students ?? this.students,
      selectedStudentId: clearStudentFilter
          ? null
          : (selectedStudentId ?? this.selectedStudentId),
      stats: stats ?? this.stats,
      pendingCount: pendingCount ?? this.pendingCount,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class HistoryController extends Notifier<HistoryState> {
  @override
  HistoryState build() {
    final repo = ref.watch(flightRepositoryProvider);
    final pending = repo.loadPendingQueue().length;
    return HistoryState(pendingCount: pending);
  }

  Future<void> refresh() async {
    final repo = ref.read(flightRepositoryProvider);
    final auth = ref.read(authControllerProvider);
    final profile = auth.profile;
    final isTeacher = profile?.isTeacherOrAdmin ?? false;
    final userId = profile?.id ?? 'offline-guest';

    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      // Tente d'abord une synchronisation automatique des vols en attente (EF-125).
      final synced = auth.isAuthenticated ? await repo.syncPendingFlights() : 0;
      final fetched = await repo.fetchFlights(
        isTeacher: isTeacher,
        currentUserId: userId,
      );
      final stats = await repo.fetchStats(
        isTeacher: isTeacher,
        displayedFlights: fetched.entries.map((e) => e.record).toList(),
      );
      final pending = repo.loadPendingQueue().length;

      state = state.copyWith(
        entries: fetched.entries,
        students: fetched.students,
        stats: stats,
        pendingCount: pending,
        isLoading: false,
        infoMessage: synced > 0
            ? '$synced vol(s) synchronisé(s) avec Supabase.'
            : null,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossible de charger l\'historique pour le moment.',
      );
    }
  }

  Future<void> syncPending() async {
    final repo = ref.read(flightRepositoryProvider);
    state = state.copyWith(isSyncing: true, clearError: true, clearInfo: true);
    try {
      final synced = await repo.syncPendingFlights();
      state = state.copyWith(
        isSyncing: false,
        infoMessage: synced > 0
            ? '$synced vol(s) synchronisé(s) avec succès.'
            : 'Aucun vol n\'a pu être synchronisé (vérifiez la connexion).',
      );
      await refresh();
    } catch (_) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Échec de la synchronisation. Les vols restent sauvegardés localement.',
      );
    }
  }

  void filterByStudent(String? studentId) {
    if (studentId == null || studentId.isEmpty) {
      state = state.copyWith(clearStudentFilter: true);
    } else {
      state = state.copyWith(selectedStudentId: studentId);
    }
  }

  Future<void> deleteFlight(FlightRecord record) async {
    final repo = ref.read(flightRepositoryProvider);
    state = state.copyWith(clearError: true, clearInfo: true);
    try {
      await repo.deleteFlight(record);
      final updated =
          state.entries.where((e) => e.record.id != record.id).toList();
      final pending = repo.loadPendingQueue().length;
      state = state.copyWith(
        entries: updated,
        stats: FlightStats.fromFlights(updated.map((e) => e.record).toList()),
        pendingCount: pending,
        infoMessage: 'Vol supprimé de l\'historique.',
      );
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Impossible de supprimer ce vol (droits insuffisants ou hors ligne).',
      );
    }
  }
}

final historyControllerProvider =
    NotifierProvider<HistoryController, HistoryState>(
  HistoryController.new,
);
