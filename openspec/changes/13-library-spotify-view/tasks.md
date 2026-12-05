# Tasks
1. [ ] Owner approves proposal, design and specs
2. [ ] Domain: `LibrarySort` enum and `LibraryState.inFolder(folderId, sort)`, with tests (recent, title, yearAsc, yearDesc, missing year last, tie by title)
3. [ ] Catalog: generalise year sorting to both directions, keeping the current newest-first behaviour for existing callers
4. [ ] Data: persist the optional `sorts` map; tests for old blob, invalid value, deleting a folder removing its entry, limits unchanged
5. [ ] Controller: `LibraryController` (create, rename, reorder, delete, move, remove, undo, set sort) with typed errors; tests with a failing repository
6. [ ] UI: folder list (rows on mobile, grid on Windows) with mosaic, counter and view toggle
7. [ ] UI: «+» menu, folder «⋯» menu, name dialog with validation, delete confirmation with redistribution notice
8. [ ] UI: folder view with back, sort picker, year under title, move to folder, remove with undo
9. [ ] UI: skeleton, per-folder empty state, error with retry, write-failure notices
10. [ ] Widget tests for create, rename, delete, move, remove, undo and sort
11. [ ] Deterministic screenshots: empty, only built-in folders, custom folders, inside a folder, name dialog, delete confirmation; existing screenshots unchanged
12. [ ] Check on the Android emulator and show each screen to the owner
13. [ ] Verify `flutter analyze --fatal-infos` and `flutter test`
14. [ ] Open PR and merge after owner confirmation
