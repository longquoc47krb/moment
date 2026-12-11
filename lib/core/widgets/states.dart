import 'package:flutter/material.dart';

import '../theme/moment_tokens.dart';
import 'buttons.dart';
import 'emoji.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  /// An [IconData] (default) or an [Emoji] for event/countdown/reminder topics.
  final Object icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.all(compact ? MomentDims.md : MomentDims.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(MomentDims.md),
            decoration: BoxDecoration(
              color: MomentColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: icon is Emoji
                ? EmojiIcon(icon as Emoji, size: 40)
                : Icon(icon as IconData, size: 28, color: MomentColors.primary),
          ),
          const SizedBox(height: MomentDims.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (message != null) ...[
            const SizedBox(height: MomentDims.xs),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.textSecondary,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: MomentDims.md),
            PrimaryButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(MomentDims.xl),
      child: CircularProgressIndicator(),
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline_rounded,
    title: 'Đã xảy ra lỗi',
    message: message,
    actionLabel: onRetry == null ? null : 'Thử lại',
    onAction: onRetry,
  );
}
