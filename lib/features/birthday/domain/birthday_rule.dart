import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clock provider allowing deterministic unit and widget tests.
final currentDateProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

/// Local demo flag to display the birthday announcement on any date (EF-99).
/// Defaults to false. Can be enabled for demos using:
/// `flutter run --dart-define=FORCE_BIRTHDAY=true`
const bool kForceShowBirthday = bool.fromEnvironment(
  'FORCE_BIRTHDAY',
  defaultValue: false,
);

/// Returns true when the annual birthday announcement should be displayed (§4.6).
///
/// Compares only [month] and [day] against [now], ignoring the year so the
/// announcement returns every year (2026, 2027, ...).
bool shouldShowBirthday(
  DateTime now, {
  bool forceShow = false,
  bool enabled = true,
  int month = 12,
  int day = 30,
}) {
  if (forceShow) return true;
  if (!enabled) return false;
  return now.month == month && now.day == day;
}
