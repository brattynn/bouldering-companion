import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/qr_code_slots_table.dart';

part 'qr_slots_dao.g.dart';

/// No insert/delete methods are exposed here on purpose — the 6 slot rows
/// are seeded once in [MigrationStrategy.onCreate] and only ever updated.
@DriftAccessor(tables: [QrCodeSlots])
class QrSlotsDao extends DatabaseAccessor<AppDatabase>
    with _$QrSlotsDaoMixin {
  QrSlotsDao(super.db);

  Stream<List<QrCodeSlot>> watchAllSlots() {
    return (select(
      qrCodeSlots,
    )..orderBy([(s) => OrderingTerm(expression: s.slotIndex)])).watch();
  }

  Future<void> updateSlot({
    required int slotIndex,
    String? memberName,
    Value<String?> imagePath = const Value.absent(),
  }) {
    return (update(qrCodeSlots)..where((s) => s.slotIndex.equals(slotIndex)))
        .write(
      QrCodeSlotsCompanion(
        memberName: memberName != null
            ? Value(memberName)
            : const Value.absent(),
        imagePath: imagePath,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
