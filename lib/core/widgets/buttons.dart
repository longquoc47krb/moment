import 'package:flutter/material.dart';

import '../glass/liquid_glass_layer.dart';

import '../theme/moment_tokens.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: MomentColors.primaryGradient,
          borderRadius: BorderRadius.circular(MomentDims.buttonRadius),
          boxShadow: [
            BoxShadow(
              color: MomentColors.primary.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(MomentDims.buttonRadius),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: MomentDims.buttonHeight,
              ),
              // heightFactor: don't expand vertically when placed in a bar.
              child: Center(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MomentDims.md,
                    vertical: MomentDims.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: Colors.white, size: 20),
                        const SizedBox(width: MomentDims.sm),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? MomentColors.danger : MomentColors.primary;
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 20),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: color,
          backgroundColor: color.withValues(alpha: 0.1),
          minimumSize: const Size.fromHeight(MomentDims.buttonHeight),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MomentDims.buttonRadius),
          ),
        ),
      ),
    );
  }
}

class MomentFab extends StatelessWidget {
  const MomentFab({super.key, required this.onPressed, this.tooltip = 'Thêm'});

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    // Tinted Liquid Glass (Vitro `Glass.Regular.tint`) where the engine
    // supports it: the list scrolling under the button refracts through it.
    final liquid = LiquidGlassProgram.supported;
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: liquid ? null : MomentColors.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: MomentColors.primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SizedBox.square(
          dimension: 56,
          child: Stack(
            children: [
              if (liquid)
                Positioned.fill(
                  child: LiquidGlassLayer(
                    radius: 28,
                    style: LiquidGlassStyle(
                      blur: 2.5,
                      refractionHeight: 12,
                      refractionAmount: 18,
                      saturation: 1.2,
                      brightness: 0.2,
                      tint: MomentColors.primary.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: const SizedBox.square(
                    dimension: 56,
                    child: Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 28,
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
