import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/purchases_dao.dart';
import 'daos/qr_slots_dao.dart';
import 'daos/routes_dao.dart';
import 'daos/visits_dao.dart';
import 'tables/purchases_table.dart';
import 'tables/qr_code_slots_table.dart';
import 'tables/routes_table.dart';
import 'tables/visit_route_logs_table.dart';
import 'tables/visits_table.dart';

part 'app_database.g.dart';

const qrSlotCount = 6;

@DriftDatabase(
  tables: [Routes, Visits, VisitRouteLogs, Purchases, QrCodeSlots],
  daos: [RoutesDao, VisitsDao, PurchasesDao, QrSlotsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.connection);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
        await batch((b) {
          b.insertAll(qrCodeSlots, [
            for (var i = 1; i <= qrSlotCount; i++)
              QrCodeSlotsCompanion.insert(slotIndex: Value(i)),
          ]);
        });
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.addColumn(visits, visits.isActive);
        }
        if (from < 3) {
          await m.addColumn(visits, visits.durationMinutes);
        }
      },
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final supportDir = await getApplicationSupportDirectory();
    final dbFile = File(
      p.join(supportDir.path, 'bouldering_companion.sqlite'),
    );
    return NativeDatabase.createInBackground(dbFile);
  });
}

/// Directory where route photos and QR code images are stored on disk.
/// The database only ever stores relative filenames within this directory.
Future<Directory> imagesDirectory() async {
  final supportDir = await getApplicationSupportDirectory();
  final dir = Directory(p.join(supportDir.path, 'images'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}
