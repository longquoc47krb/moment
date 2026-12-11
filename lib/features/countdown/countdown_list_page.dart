import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/moment_tokens.dart';
import '../../core/widgets/emoji.dart';
import '../../core/ticker.dart';
import '../../core/widgets/states.dart';
import '../../data/providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/queries.dart';
import 'countdown_card.dart';

class CountdownListPage extends ConsumerStatefulWidget {
  const CountdownListPage({super.key});

  @override
  ConsumerState<CountdownListPage> createState() => _CountdownListPageState();
}

class _CountdownListPageState extends ConsumerState<CountdownListPage> {
  final _search = TextEditingController();
  bool _searching = false;
  bool _grid = true;
  bool _archived = false;
  int? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final countdowns = ref.watch(countdownsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final now = ref.watch(minuteTickProvider).value ?? DateTime.now();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MomentDims.screenPadding,
              MomentDims.sm,
              MomentDims.sm,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _searching
                      ? TextField(
                          controller: _search,
                          autofocus: true,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Tìm sự kiện…',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        )
                      : Text(
                          'Đếm ngược',
                          style: theme.textTheme.headlineMedium,
                        ),
                ),
                IconButton(
                  tooltip: _searching ? 'Đóng tìm kiếm' : 'Tìm kiếm',
                  icon: Icon(
                    _searching ? Icons.close_rounded : Icons.search_rounded,
                  ),
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _search.clear();
                  }),
                ),
                IconButton(
                  tooltip: _grid ? 'Dạng danh sách' : 'Dạng lưới',
                  icon: Icon(
                    _grid
                        ? Icons.view_agenda_outlined
                        : Icons.grid_view_rounded,
                  ),
                  onPressed: () => setState(() => _grid = !_grid),
                ),
                PopupMenuButton<bool>(
                  tooltip: 'Bộ lọc',
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (v) => setState(() => _archived = v),
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(
                      value: false,
                      checked: !_archived,
                      child: const Text('Đang theo dõi'),
                    ),
                    CheckedPopupMenuItem(
                      value: true,
                      checked: _archived,
                      child: const Text('Đã lưu trữ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: MomentDims.screenPadding,
                vertical: MomentDims.sm,
              ),
              children: [
                _CategoryChip(
                  label: 'Tất cả',
                  selected: _categoryId == null,
                  onTap: () => setState(() => _categoryId = null),
                ),
                for (final c in categories)
                  _CategoryChip(
                    label: c.name,
                    selected: _categoryId == c.id,
                    color: Color(c.colorValue),
                    onTap: () => setState(() => _categoryId = c.id),
                  ),
              ],
            ),
          ),
          Expanded(
            child: countdowns.when(
              loading: () => const LoadingState(),
              error: (e, _) => ErrorState(
                message: '$e',
                onRetry: () => ref.invalidate(countdownsProvider),
              ),
              data: (all) {
                final items = filterCountdowns(
                  all,
                  query: _search.text,
                  categoryId: _categoryId,
                  archived: _archived,
                );
                if (items.isEmpty) {
                  final filtering =
                      _search.text.isNotEmpty || _categoryId != null;
                  return Center(
                    child: EmptyState(
                      icon: _archived
                          ? Icons.inventory_2_outlined
                          : Emoji.hourglass,
                      title: filtering
                          ? 'Không tìm thấy sự kiện'
                          : _archived
                          ? 'Chưa có sự kiện lưu trữ'
                          : 'Chưa có sự kiện đếm ngược',
                      message: filtering
                          ? 'Thử từ khóa hoặc danh mục khác.'
                          : _archived
                          ? null
                          : 'Tạo sự kiện để theo dõi ngày quan trọng.',
                      actionLabel: filtering || _archived
                          ? null
                          : 'Tạo sự kiện',
                      onAction: () => context.push('/countdown/new'),
                    ),
                  );
                }
                return _grid
                    ? _GridBody(items: items, now: now)
                    : _ListBody(items: items, now: now);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = MomentColors.primary,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: MomentDims.sm),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: color.withValues(alpha: 0.2),
      side: BorderSide.none,
      onSelected: (_) => onTap(),
    ),
  );
}

const _bottomPad = 120.0;

class _ListBody extends StatelessWidget {
  const _ListBody({required this.items, required this.now});
  final List<Countdown> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(
      MomentDims.screenPadding,
      MomentDims.sm,
      MomentDims.screenPadding,
      _bottomPad,
    ),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: MomentDims.md),
    itemBuilder: (_, i) => CountdownCard(
      countdown: items[i],
      now: now,
      hero: i == 0 && items[i].isPinned,
      onTap: () => context.push('/countdown/${items[i].id}'),
    ),
  );
}

class _GridBody extends StatelessWidget {
  const _GridBody({required this.items, required this.now});
  final List<Countdown> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final first = items.first;
    final hasHero = first.isPinned;
    final rest = hasHero ? items.skip(1).toList() : items;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            MomentDims.screenPadding,
            MomentDims.sm,
            MomentDims.screenPadding,
            0,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (hasHero)
                Padding(
                  padding: const EdgeInsets.only(bottom: MomentDims.md),
                  child: CountdownCard(
                    countdown: first,
                    now: now,
                    hero: true,
                    onTap: () => context.push('/countdown/${first.id}'),
                  ),
                ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            MomentDims.screenPadding,
            0,
            MomentDims.screenPadding,
            _bottomPad,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: MomentDims.md,
              crossAxisSpacing: MomentDims.md,
              // Scales with the user's text size so content never overflows.
              mainAxisExtent: MediaQuery.textScalerOf(context)
                  .clamp(minScaleFactor: 1, maxScaleFactor: 1.8)
                  .scale(188),
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => CountdownCard(
                countdown: rest[i],
                now: now,
                onTap: () => context.push('/countdown/${rest[i].id}'),
              ),
              childCount: rest.length,
            ),
          ),
        ),
      ],
    );
  }
}
