import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/clock.dart';
import '../../core/theme/moment_tokens.dart';
import '../../data/providers.dart';
import '../../core/event_theme/event_theme_providers.dart';
import 'widget_previews.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/glass.dart';
import '../../core/widgets_sync/widget_catalog.dart';

/// Lets the user add any shipped widget to the home screen.
class WidgetGalleryPage extends ConsumerStatefulWidget {
  const WidgetGalleryPage({super.key});

  @override
  ConsumerState<WidgetGalleryPage> createState() => _WidgetGalleryPageState();
}

class _WidgetGalleryPageState extends ConsumerState<WidgetGalleryPage> {
  late final Future<bool> _pinSupported = _checkPin();

  Future<bool> _checkPin() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _add(WidgetSpec w, bool canPin) async {
    if (!canPin) {
      showSnack(
        context,
        'Launcher không hỗ trợ thêm tự động. Nhấn giữ màn hình chính → '
        'Widget → Moment.',
      );
      return;
    }
    try {
      await HomeWidget.requestPinWidget(
        qualifiedAndroidName: 'com.moment.moment.${w.androidName}',
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Không thể thêm widget');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final data = WidgetPreviewData.from(
      now: ref.watch(clockProvider)(),
      countdowns: ref.watch(countdownsProvider).value ?? const [],
      tasks: ref.watch(tasksProvider).value ?? const [],
      reminders: ref.watch(remindersProvider).value ?? const [],
      defaultTheme: ref.watch(defaultThemeProvider),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MomentBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Quay lại',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Text('Widget', style: theme.textTheme.headlineSmall),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<bool>(
                  future: _pinSupported,
                  builder: (context, snap) {
                    final canPin = snap.data ?? false;
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        MomentDims.screenPadding,
                        MomentDims.md,
                        MomentDims.screenPadding,
                        MomentDims.xl,
                      ),
                      itemCount: widgetCatalog.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: MomentDims.md),
                      itemBuilder: (context, i) {
                        final w = widgetCatalog[i];
                        return GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                  ),
                                  child: FittedBox(
                                    child: WidgetPreview(spec: w, data: data),
                                  ),
                                ),
                              ),
                              const SizedBox(height: MomentDims.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${w.title} · ${w.size}',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          w.description,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: p.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Thêm ${w.title}',
                                    icon: const Icon(
                                      Icons.add_circle_outline_rounded,
                                    ),
                                    color: MomentColors.primary,
                                    onPressed: () => _add(w, canPin),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
