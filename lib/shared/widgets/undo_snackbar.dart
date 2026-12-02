import 'package:material_ui/material_ui.dart';

/// How long an undo notice stays on screen.
const Duration undoSnackBarDuration = Duration(seconds: 5);

/// Shows [message] with a "Deshacer" action that runs [onUndo].
///
/// Flutter keeps a snackbar with an action on screen until it is dismissed,
/// so it is told to go away on its own after [undoSnackBarDuration]. Replaces
/// any notice already showing.
void showUndoSnackBar(
  ScaffoldMessengerState? messenger, {
  required String message,
  required Future<void> Function() onUndo,
}) {
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: undoSnackBarDuration,
        persist: false,
        action: SnackBarAction(label: 'Deshacer', onPressed: onUndo),
      ),
    );
}
