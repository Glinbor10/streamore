import 'package:material_ui/material_ui.dart';

/// Closes the player and returns to the screen that opened it.
///
/// Uses the Navigator instead of `GoRouter.of(context).pop()` so it behaves
/// the same whether the player was opened from a catalog tab or from
/// "Continue watching" (which pushes the series detail first).
void popPlayer(BuildContext context) => Navigator.of(context).maybePop();
