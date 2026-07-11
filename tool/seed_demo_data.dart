// Populates the app's real local database with realistic sample data —
// handy for screenshots or just trying the app out with something in it.
// Uses raw sqlite3 (not the Flutter-dependent app code) so it can run as a
// plain `dart run` script.
//
// Usage: run the app once first (so the DB file and its directory exist),
// close it, then run:
//   dart run tool/seed_demo_data.dart
// and reopen the app.
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  final appData = Platform.environment['APPDATA'];
  if (appData == null) {
    stderr.writeln('APPDATA environment variable not set (Windows only).');
    exit(1);
  }
  final dbPath = p.join(
    appData,
    'com.bratt.boulderingcompanion',
    'bouldering_companion',
    'bouldering_companion.sqlite',
  );
  if (!File(dbPath).existsSync()) {
    stderr.writeln('No database found at $dbPath — run the app once first.');
    exit(1);
  }

  final db = sqlite3.open(dbPath);

  int insertRoute(String name, int vGrade, {String? notes, int archived = 0}) {
    db.execute(
      'INSERT INTO routes (name, v_grade, notes, is_archived, created_at) '
      'VALUES (?, ?, ?, ?, ?)',
      [name, vGrade, notes, archived, DateTime.now().millisecondsSinceEpoch ~/ 1000],
    );
    return db.lastInsertRowId;
  }

  int insertVisit(DateTime date) {
    db.execute('INSERT INTO visits (date) VALUES (?)', [
      date.millisecondsSinceEpoch ~/ 1000,
    ]);
    return db.lastInsertRowId;
  }

  void insertLog(
    int visitId,
    int routeId, {
    int sends = 0,
    int fails = 0,
    String? notes,
  }) {
    db.execute(
      'INSERT INTO visit_route_logs (visit_id, route_id, sends, fails, notes) '
      'VALUES (?, ?, ?, ?, ?)',
      [visitId, routeId, sends, fails, notes],
    );
  }

  final orange = insertRoute(
    'Orange Traverse',
    4,
    notes: 'Crimpy start, big move to the jug at the lip.',
  );
  final blue = insertRoute('Blue Slab', 2);
  final purpleRoof = insertRoute(
    'Purple Roof Problem',
    6,
    notes: 'Heel hook the whole way, watch the sloper at the top.',
  );
  insertRoute('Green Pinch Corner', 3);
  insertRoute('Yellow Dyno', 5, archived: 1);

  final v1 = insertVisit(DateTime(2026, 7, 1));
  insertLog(v1, orange, sends: 2, fails: 3);
  insertLog(v1, blue, sends: 4, fails: 0);

  final v2 = insertVisit(DateTime(2026, 7, 5));
  insertLog(v2, orange, sends: 1, fails: 1, notes: 'Finally stuck the crux move!');
  insertLog(v2, purpleRoof, sends: 0, fails: 5);

  final v3 = insertVisit(DateTime(2026, 7, 9));
  insertLog(v3, purpleRoof, sends: 1, fails: 2);

  db.execute(
    'INSERT INTO purchases (amount_cents, description, date) VALUES (?, ?, ?)',
    [4500, 'Monthly membership', DateTime(2026, 7, 1).millisecondsSinceEpoch ~/ 1000],
  );
  db.execute(
    'INSERT INTO purchases (amount_cents, description, date) VALUES (?, ?, ?)',
    [1899, 'Chalk bag', DateTime(2026, 7, 3).millisecondsSinceEpoch ~/ 1000],
  );

  db.execute(
    'UPDATE qr_code_slots SET member_name = ? WHERE slot_index = 1',
    ['Alex'],
  );
  db.execute(
    'UPDATE qr_code_slots SET member_name = ? WHERE slot_index = 2',
    ['Sam'],
  );

  db.close();
  stdout.writeln('Seed complete.');
}
