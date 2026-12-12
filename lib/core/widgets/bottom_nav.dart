import 'package:flutter/material.dart';

import '../theme/moment_tokens.dart';
import 'glass.dart';

class NavItemData {
  const NavItemData(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class CustomBottomNavigation extends StatelessWidget {
  const CustomBottomNavigation({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<NavItemData> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MomentDims.md,
          0,
          MomentDims.md,
          MomentDims.sm,
        ),
        child: GlassCard(
          blur: true,
          radius: 28,
          // Navy veil keeps the labels readable over the Aurora light.
          veil: Theme.of(context).brightness == Brightness.dark
              ? MomentColors.midnight.withValues(alpha: 0.62)
              : null,
          padding: const EdgeInsets.symmetric(vertical: MomentDims.sm),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == currentIndex,
                    button: true,
                    label: items[i].label,
                    child: InkResponse(
                      onTap: () => onTap(i),
                      radius: 36,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              i == currentIndex
                                  ? items[i].activeIcon
                                  : items[i].icon,
                              size: MomentDims.iconSize,
                              color: i == currentIndex
                                  ? MomentColors.primary
                                  : p.textSecondary,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: i == currentIndex
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: i == currentIndex
                                    ? MomentColors.primary
                                    : p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
