# Tasks
1. [x] Owner approves proposal, design and specs
2. [x] Domain: `LibrarySort` enum and `LibraryState.inFolder(folderId, sort)`, with tests (recent, title, yearAsc, yearDesc, missing year last, tie by title)
3. [x] Ordering: `sortLibraryItems` in the app layer (title and both year directions), reusing `releaseYear` from the catalog
4. [x] Data: persist the optional `sorts` map; tests for old blob, invalid value, deleting a folder removing its entry, limits unchanged
5. [x] Actions: `LibraryActions` (create, rename, reorder, delete, move, remove, restore, set sort) returning success; tests with a failing repository
6. [x] UI: folder list (rows on mobile, grid on Windows) with mosaic, counter and view toggle
7. [x] UI: «+» opens the name dialog, folder «⋯» menu, name validation, delete confirmation with redistribution notice
8. [x] UI: folder view with back, sort picker, year under title, move to folder, remove with undo
9. [x] UI: per-folder empty state, error with retry, write-failure notices (tested)
9b. [x] Skeleton while loading (implemented and tested; seen briefly on the emulator at startup)
10. [x] Widget tests for create, rename, delete, move, remove, undo and sort
11. [x] Deterministic screenshots for both platforms: folder list, menu, inside a folder, sort sheet, name dialog, delete confirmation and empty state
12. [x] Checked on the Android emulator (grid and list, menus, sort, move, remove and undo, create, duplicate name, delete confirmation, back); owner's manual pass pending
13. [ ] Verify `flutter analyze --fatal-infos` and `flutter test`
14. [ ] Open PR and merge after owner confirmation
