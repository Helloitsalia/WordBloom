import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/services/user_data_maintenance_service.dart';

void main() {
  group('Six-month retention cutoff', () {
    test('subtracts six calendar months', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(DateTime(2026, 12, 22)),
        DateTime.utc(2026, 6, 22),
      );
    });

    test('handles previous calendar year', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(DateTime(2026, 3, 15)),
        DateTime.utc(2025, 9, 15),
      );
    });

    test('clamps to the last day of a shorter month', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(DateTime(2026, 12, 31)),
        DateTime.utc(2026, 6, 30),
      );
    });

    test('handles February in a non-leap year', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(DateTime(2026, 8, 31)),
        DateTime.utc(2026, 2, 28),
      );
    });

    test('handles February in a leap year', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(DateTime(2028, 8, 31)),
        DateTime.utc(2028, 2, 29),
      );
    });

    test('ignores time of day', () {
      expect(
        UserDataMaintenanceService.retentionCutoff(
          DateTime(2026, 12, 22, 23, 59, 59),
        ),
        DateTime.utc(2026, 6, 22),
      );
    });
  });
}
