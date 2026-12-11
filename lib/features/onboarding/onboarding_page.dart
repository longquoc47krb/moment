import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/notifications/notification_sync.dart';
import '../../core/settings/settings_providers.dart';
import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass.dart';

class _Slide {
  const _Slide(this.icon, this.color, this.title, this.body);
  final IconData icon;
  final Color color;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    Icons.timer_outlined,
    MomentColors.primary,
    'Đếm ngược sự kiện',
    'Theo dõi từng ngày, giờ, phút đến những khoảnh khắc quan trọng.',
  ),
  _Slide(
    Icons.notifications_none_rounded,
    MomentColors.secondary,
    'Nhắc hẹn đúng thời điểm',
    'Lời nhắc một lần hoặc lặp lại, hoạt động cả khi ứng dụng đã đóng.',
  ),
  _Slide(
    Icons.check_circle_outline_rounded,
    MomentColors.mint,
    'Danh sách công việc hiệu quả',
    'Ưu tiên, checklist và deadline, tất cả lưu ngay trên máy của bạn.',
  ),
];

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingDoneProvider.notifier).complete();
    // Asked here, in response to a tap, as Android 13+ requires.
    try {
      await ref
          .read(notificationPlatformProvider)
          .requestNotificationPermission();
    } catch (_) {}
    if (mounted) context.go(Routes.dashboard);
  }

  void _next() {
    if (_page == _slides.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final last = _page == _slides.length - 1;
    return MomentBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(MomentDims.screenPadding),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text('Bỏ qua'),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) {
                      final s = _slides[i];
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: MediaQuery.sizeOf(context).height * 0.5,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(40),
                                decoration: BoxDecoration(
                                  color: s.color.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(s.icon, size: 72, color: s.color),
                              ),
                              const SizedBox(height: MomentDims.xl),
                              Text(
                                s.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: MomentDims.sm),
                              Text(
                                s.body,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _page ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page
                              ? MomentColors.primary
                              : p.textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: MomentDims.lg),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: last ? 'Bắt đầu' : 'Tiếp tục',
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
