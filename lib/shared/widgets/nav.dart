import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:streamora/shared/theme/app_theme.dart';
import 'package:streamora/shared/widgets/focus_ring.dart';
import 'package:streamora/shared/widgets/logo.dart';

/// Set to false to skip the blur behind the floating bar (low-end devices).
const enableNavBlur = true;

/// One entry of the main navigation.
class NavItem {
  /// Creates an entry. [id] is used to build stable widget keys.
  const new({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  /// Short identifier, e.g. `movies`.
  final String id;

  /// Human readable label (also used as tooltip).
  final String label;

  /// Icon when not selected.
  final IconData icon;

  /// Icon when selected.
  final IconData selectedIcon;
}

/// Floating, rounded navigation bar for phones (Revolut / Trade Republic
/// style): the selected item expands into a cyan pill with its label.
class FloatingPillNavBar extends StatelessWidget {
  /// Creates the bar.
  const new({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Entries to show.
  final List<NavItem> items;

  /// Currently selected index.
  final int selectedIndex;

  /// Called with the tapped index.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final bar = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.text.withValues(alpha: 0.08)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                flex: i == selectedIndex ? 5 : 3,
                child: _PillItem(
                  item: items[i],
                  selected: i == selectedIndex,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: enableNavBlur
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: bar,
                )
              : bar,
        ),
      ),
    );
  }
}

class _PillItem extends StatelessWidget {
  const new({required this.item, required this.selected, required this.onTap});

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: item.label,
      child: FocusRing(
        borderRadius: 26,
        child: InkWell(
          key: Key('nav-${item.id}'),
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 52,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.18)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  color: selected ? AppColors.accent : AppColors.textMuted,
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Navigation rail for wide windows (Stremio style).
///
/// Every destination, and the sign-out action, always shows its name: beside
/// the icon when [extended], under it otherwise.
class IconRail extends StatelessWidget {
  /// Creates the rail.
  const new({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.onLogout,
    this.extended = false,
    super.key,
  });

  /// Entries to show.
  final List<NavItem> items;

  /// Currently selected index.
  final int selectedIndex;

  /// Called with the tapped index.
  final ValueChanged<int> onSelected;

  /// Called when the sign-out button is pressed.
  final VoidCallback onLogout;

  /// Whether labels sit beside the icons (wide window) or under them.
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 220 : 84,
      color: AppColors.surface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: extended ? 12 : 8),
          child: Column(
            children: [
              const SizedBox(height: 16),
              if (extended)
                const Row(
                  children: [
                    SizedBox(width: 8),
                    StreamoraLogo(size: 32),
                    SizedBox(width: 10),
                    Text(
                      'Streamore',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                )
              else
                const StreamoraLogo(size: 36),
              const SizedBox(height: 24),
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _RailButton(
                    key: Key('nav-${items[i].id}'),
                    label: items[i].label,
                    icon: i == selectedIndex
                        ? items[i].selectedIcon
                        : items[i].icon,
                    selected: i == selectedIndex,
                    extended: extended,
                    onTap: () => onSelected(i),
                  ),
                ),
              const Spacer(),
              _RailButton(
                key: const Key('logout'),
                label: 'Cerrar sesión',
                icon: Icons.logout,
                selected: false,
                extended: extended,
                destructive: true,
                onTap: onLogout,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.selected,
    required this.extended,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  /// Draws the button in the destructive red.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      icon,
      color: destructive
          ? AppColors.live
          : selected
          ? AppColors.accent
          : AppColors.textMuted,
    );
    final text = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: extended ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        // The selected label sits on the accent pill, so it uses the
        // primary text color for contrast.
        color: destructive
            ? AppColors.live
            : selected
            ? AppColors.text
            : AppColors.textMuted,
        fontSize: extended ? 14 : 11,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    return FocusRing(
      borderRadius: 16,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          constraints: BoxConstraints(minHeight: extended ? 52 : 64),
          padding: EdgeInsets.symmetric(
            horizontal: extended ? 16 : 4,
            vertical: extended ? 8 : 6,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: extended
              ? Row(
                  children: [
                    iconWidget,
                    const SizedBox(width: 14),
                    Expanded(child: text),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [iconWidget, const SizedBox(height: 4), text],
                ),
        ),
      ),
    );
  }
}
