# Live visits: Start → Finalize

## Motivation
Previously, `Visits` could only be created after the fact via the bulk
"Log Visit" form (pick a date, tick routes, save all at once). There was no
way to start a session on arrival at the gym and add routes to it as you
climbed — the only way to add a route to an already-saved visit was to
delete the whole visit and re-enter everything. `VisitDetailScreen` already
supported adding/editing/removing individual route logs and changing the
date after creation, so the missing piece was purely a "this visit is still
in progress" state plus an entry point that creates a visit immediately
(rather than only on final save) and drops you into that same editing UI.

## Schema change
Added `Visits.isActive` (`BoolColumn`, default `false`). Chose a plain
boolean over a richer status enum (e.g. `active` / `finalized` / `paused` /
`cancelled`) because only two states were requested; a boolean is the
simplest thing that satisfies the requirement, and nothing here blocks
migrating to an enum later if more states are needed. Bumped
`schemaVersion` 1 → 2 with `m.addColumn(visits, visits.isActive)` in
`onUpgrade`. All historical rows default to `false` (finalized), which is
correct — every existing visit was already a completed session.

No new start/end timestamp columns were added. A visit's single `date`
column doubles as the start time (`startVisit()` sets `date: DateTime.now()`),
consistent with how the rest of the app already treats a visit as a
single-day event rather than a timed session. Duration tracking was out of
scope and can be added later without touching this feature's shape.

## Single active visit, enforced only in the UI
Only one visit is expected to be active at a time. This is enforced by the
"Log Visit" screen's CTA switching from "Start Visit" to "Continue Active
Visit" once `activeVisitProvider` has a value — there is no database
uniqueness constraint. Acceptable because this is a single-user local app
with no concurrent writers; a DB-level constraint would add migration/edge
case complexity (what happens on conflict?) for a scenario the UI already
prevents.

## Editing after finalize
Deliberately required no changes to `addLogEntry` / `updateLogEntry` /
`deleteLogEntry` / `updateVisitDate` / `deleteVisit` in `VisitsDao` — they
already operate on any visit regardless of `isActive`. Finalizing a visit
(`finalizeVisit`) only flips the flag for UI purposes (hides the "Finish
Visit" button, drops the "In progress" chip/label). This directly satisfies
the requirement that visits stay editable after finalization, for free.

There is currently no "reopen a finalized visit" action — once finished,
the only way back to an "in progress" look is if a bug needs fixing via
direct edits, which remain fully available anyway. Deferred since it wasn't
requested.

## Where things live
- Schema: `lib/core/db/tables/visits_table.dart`, migration in
  `lib/core/db/app_database.dart`.
- DAO: `VisitsDao.startVisit()`, `finalizeVisit(id)`, `watchActiveVisit()`
  in `lib/core/db/daos/visits_dao.dart`.
- Provider: `activeVisitProvider` in
  `lib/features/visits/application/visits_providers.dart`.
- Entry point: "Start Visit" / "Continue Active Visit" button on
  `lib/features/log_visit/presentation/log_visit_screen.dart` (the app's
  home/root route), which pushes into the existing
  `lib/features/visits/presentation/visit_detail_screen.dart` — reused
  as-is as the "live" add-routes screen, plus a new "Finish Visit" AppBar
  action shown only while `isActive`.
- Visual indicator: "In progress" chip on the visit card in
  `lib/features/visits/presentation/visits_list_screen.dart` and subtitle
  on the detail screen's date row.
