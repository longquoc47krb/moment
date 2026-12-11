import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../format.dart';
import '../theme/moment_tokens.dart';
import 'buttons.dart';
import 'glass.dart';

/// Full-screen form with a title bar and a bottom primary action.
class FormScaffold extends StatelessWidget {
  const FormScaffold({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.saveLabel = 'Lưu',
    this.actions,
  });

  final String title;
  final List<Widget> children;
  final VoidCallback? onSave;
  final String saveLabel;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return MomentBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(title),
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          actions: actions,
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            MomentDims.screenPadding,
            MomentDims.sm,
            MomentDims.screenPadding,
            MomentDims.xl,
          ),
          children: children,
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(MomentDims.screenPadding),
            child: PrimaryButton(label: saveLabel, onPressed: onSave),
          ),
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: MomentDims.md, bottom: MomentDims.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class MomentTextField extends StatelessWidget {
  const MomentTextField({
    super.key,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.validator,
    this.autofocus = false,
    this.onSubmitted,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final String? Function(String?)? validator;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    minLines: maxLines > 1 ? 2 : 1,
    validator: validator,
    autofocus: autofocus,
    onFieldSubmitted: onSubmitted,
    textInputAction: textInputAction,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(hintText: hint),
  );
}

/// Row-style tile that opens a picker. [value] null shows [placeholder].
class PickerTile extends StatelessWidget {
  const PickerTile({
    super.key,
    required this.icon,
    required this.onTap,
    this.value,
    this.placeholder = 'Chưa chọn',
    this.onClear,
    this.trailing,
  });

  final IconData icon;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final has = value != null;
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(MomentDims.inputRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(MomentDims.inputRadius),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MomentDims.md),
            child: Row(
              children: [
                Icon(icon, size: 20, color: MomentColors.primary),
                const SizedBox(width: MomentDims.sm + 4),
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: has ? p.textPrimary : p.textSecondary,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
                if (has && onClear != null)
                  IconButton(
                    tooltip: 'Xóa',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: onClear,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Single-select chips.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.colorOf,
  });

  final List<T> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;
  final Color Function(T)? colorOf;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: MomentDims.sm,
      runSpacing: MomentDims.sm,
      children: [
        for (final o in options)
          ChoiceChip(
            label: Text(labelOf(o)),
            selected: o == selected,
            selectedColor: (colorOf?.call(o) ?? MomentColors.primary)
                .withValues(alpha: 0.18),
            side: BorderSide.none,
            onSelected: (_) => onSelected(o),
          ),
      ],
    );
  }
}

Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
  DateTime? last,
}) => showDatePicker(
  context: context,
  initialDate: initial,
  firstDate: first ?? DateTime(2000),
  lastDate: last ?? DateTime(2100),
  helpText: 'Chọn ngày',
  cancelText: 'Hủy',
  confirmText: 'Chọn',
);

Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) =>
    showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Chọn giờ',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );

DateTime combine(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Xóa',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Hủy'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: destructive
              ? TextButton.styleFrom(foregroundColor: MomentColors.danger)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showSnack(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}

String? requiredValidator(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập nội dung' : null;

/// Formats a [DateTime] with optional time for display in tiles.
String describeDeadline(DateTime d, bool hasTime) =>
    hasTime ? formatDateTime(d) : formatDate(d);
