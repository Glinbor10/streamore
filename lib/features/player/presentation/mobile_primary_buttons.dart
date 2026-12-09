import 'package:material_ui/material_ui.dart';

/// How far the step buttons jump.
const Duration seekStep = Duration(seconds: 10);

/// Icon size of the skip and step buttons, bigger than the bottom bar icons.
const double primaryIconSize = 36;

/// Buttons of the middle row of the mobile controls.
///
/// Movies and episodes get "back 10 s" and "forward 10 s" around [play];
/// [isLive] streams have no timeline, so they only get [previous] and [next].
List<Widget> mobilePrimaryButtons({
  required bool isLive,
  required Widget previous,
  required Widget play,
  required Widget next,
  required void Function(Duration delta) onSeek,
}) => [
  const Spacer(flex: 2),
  previous,
  const Spacer(),
  if (!isLive) ...[
    _StepButton(
      tooltip: 'Retroceder 10 s',
      icon: Icons.replay_10,
      onPressed: () => onSeek(-seekStep),
    ),
    const Spacer(),
  ],
  play,
  const Spacer(),
  if (!isLive) ...[
    _StepButton(
      tooltip: 'Avanzar 10 s',
      icon: Icons.forward_10,
      onPressed: () => onSeek(seekStep),
    ),
    const Spacer(),
  ],
  next,
  const Spacer(flex: 2),
];

class _StepButton extends StatelessWidget {
  const new({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon),
    iconSize: primaryIconSize,
    color: Colors.white,
    onPressed: onPressed,
  );
}
