import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/drone_model.dart';
import '../data/drone_repository.dart';

/// Mémorise l'identifiant du drone sélectionné (Kestrel H6 par défaut — EF-06).
class SelectedDroneIdController extends Notifier<String> {
  @override
  String build() => DroneModel.defaultDroneId;

  void select(String droneId) {
    state = droneId;
  }
}

final selectedDroneIdProvider =
    NotifierProvider<SelectedDroneIdController, String>(
  SelectedDroneIdController.new,
);

/// Retourne le modèle complet du drone sélectionné (avec repli sûr).
final selectedDroneProvider = Provider<DroneModel>((ref) {
  final catalog =
      ref.watch(droneCatalogProvider).value ?? DroneModel.fallbackCatalog;
  final selectedId = ref.watch(selectedDroneIdProvider);

  for (final drone in catalog) {
    if (drone.id == selectedId) return drone;
  }
  return catalog.isNotEmpty ? catalog.first : DroneModel.fallbackCatalog[1];
});
