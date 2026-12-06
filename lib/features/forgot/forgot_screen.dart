import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/database.dart';
import '../../shared/services/haptic_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/brand_backpack_icon.dart';
import '../../shared/widgets/empty_state_card.dart';
import 'record_forgot_sheet.dart';

class ForgotScreen extends ConsumerStatefulWidget {
  const ForgotScreen({super.key});

  @override
  ConsumerState<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends ConsumerState<ForgotScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  int _departedCount = 0;
  int _forgotCount = 0;
  int _streakCount = 0;
  List<({GlobalItem item, bool isHighRisk})> _ranking = [];
  List<({ForgotRecord record, String itemName, String itemEmoji, String? listName})> _timeline =
      [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final checklistRepo = ref.read(checklistRepositoryProvider);
      final sessionRepo = ref.read(packSessionRepositoryProvider);

      final stats = await checklistRepo.getForgotStats();
      final streak = await sessionRepo.getStreakZeroForgot();
      final ranking = await checklistRepo.getTopForgottenItems();
      final timeline = await checklistRepo.getRecentForgotRecords();

      if (mounted) {
        setState(() {
          _departedCount = stats.departedCount;
          _forgotCount = stats.forgotCount;
          _streakCount = streak;
          _ranking = ranking;
          _timeline = timeline;
          _hasError = false;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  void _openRecordSheet() {
    HapticService.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RecordForgotSheet(
        onRecorded: _loadData,
      ),
    );
  }

  Future<void> _deleteRecord(String recordId) async {
    HapticService.lightImpact();
    final checklistRepo = ref.read(checklistRepositoryProvider);
    await checklistRepo.deleteForgotRecord(recordId);
    await _loadData();

    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('已删除该遗忘记录'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatRecordTime(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final isToday = local.year == now.year && local.month == now.month && local.day == now.day;
    final timeStr = DateFormat('HH:mm').format(local);
    if (isToday) {
      return '今天 $timeStr';
    }
    return '${DateFormat('M月d日').format(local)} $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Keep stats, ranking, and timeline synced across IndexedStack tab switches
    ref.listen(allChecklistsStreamProvider, (_, _) {
      _loadData();
    });
    final reducedMotion =
        ref.watch(reducedMotionProvider) || MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('遗忘记录'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onDark,
                minimumSize: const Size(0, 38),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
              onPressed: _openRecordSheet,
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: Text(
                '记一笔',
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.onDark,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: AppCard(
                      variant: AppCardVariant.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '加载遗忘记录失败，请重试',
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () {
                              HapticService.selection();
                              setState(() {
                                _isLoading = true;
                                _hasError = false;
                              });
                              _loadData();
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('重试'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    slivers: [
                      // 1. Subtitle hint directly under unified AppBar
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                          child: Text(
                            '忘过的东西会被标成高危，下次排在最前面',
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ),

                      // 2. Statistics Card (出门次数, 遗忘次数, 连续零遗漏)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: AppCard(
                            variant: AppCardVariant.primary,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: Row(
                              children: [
                                _buildStatItem(context, '出门次数', '$_departedCount', AppColors.textPrimary),
                                Container(width: 1, height: 32, color: AppColors.border),
                                _buildStatItem(context, '遗忘次数', '$_forgotCount', AppColors.danger),
                                Container(width: 1, height: 32, color: AppColors.border),
                                _buildStatItem(context, '连续零遗漏', '$_streakCount', AppColors.done),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Empty State or Data Sections
                      if (_timeline.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                              child: const EmptyStateCard(
                                title: '还没有忘过东西，继续保持',
                                subtitle: '出门前带齐物品，漏带时点右上角记一笔',
                                showCheck: true,
                              ),
                            ),
                          ),
                        )
                      else ...[
                        // 3. "最常忘的东西" Ranking
                        if (_ranking.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                              child: Text(
                                '最常忘的东西',
                                style: textTheme.titleLarge,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: AppCard(
                                variant: AppCardVariant.primary,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Column(
                                  children: [
                                    for (int i = 0; i < _ranking.length; i++)
                                      _buildRankingItem(
                                        context,
                                        i + 1,
                                        _ranking[i],
                                        reducedMotion: reducedMotion,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],

                        // 4. "最近记录" Timeline
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('最近记录', style: textTheme.titleLarge),
                                Text('左滑可删除', style: textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = _timeline[index];
                              final listName = item.listName ?? '未关联清单';
                              final timeStr = _formatRecordTime(item.record.createdAt);

                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                child: Dismissible(
                                  key: Key(item.record.id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    decoration: BoxDecoration(
                                      color: AppColors.danger,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.delete_rounded, color: AppColors.onDark, size: 20),
                                        const SizedBox(width: 4),
                                        Text(
                                          '删除',
                                          style: textTheme.labelLarge?.copyWith(
                                            color: AppColors.onDark,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  onDismissed: (_) => _deleteRecord(item.record.id),
                                  child: AppCard(
                                    variant: AppCardVariant.secondary,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: const BoxDecoration(
                                            color: AppColors.secondaryBg,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: ChecklistAvatar(
                                            emoji: item.itemEmoji,
                                            size: 22,
                                            strokeWidth: 1.8,
                                            strokeColor: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '忘了 ${item.itemName}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.titleMedium,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '$timeStr · $listName',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodyMedium?.copyWith(
                                                  fontFeatures: const [FontFeature.tabularFigures()],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: _timeline.length,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 108)),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatItem(BuildContext context, String label, String value, Color valueColor) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildRankingItem(
    BuildContext context,
    int rank,
    ({GlobalItem item, bool isHighRisk}) data, {
    bool reducedMotion = false,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final maxCount = _ranking.first.item.forgotCount;
    final ratio = maxCount > 0 ? (data.item.forgotCount / maxCount).clamp(0.05, 1.0) : 0.0;
    final isHighRisk = data.isHighRisk;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: rank + avatar + name + high-risk badge + count
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isHighRisk ? AppColors.dangerLight : AppColors.secondaryBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isHighRisk ? AppColors.danger : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ChecklistAvatar(
                emoji: data.item.emoji,
                size: 19,
                strokeWidth: 1.8,
                strokeColor: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  data.item.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge,
                ),
              ),
              if (isHighRisk) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '高危',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              const SizedBox(width: 8),
              Text(
                '${data.item.forgotCount} 次',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Bottom row: full-width animated horizontal progress bar
          LayoutBuilder(
            builder: (context, constraints) {
              final targetWidth = constraints.maxWidth * ratio;
              return Stack(
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryBg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: reducedMotion ? targetWidth : 0.0,
                      end: targetWidth,
                    ),
                    duration: reducedMotion
                        ? Duration.zero
                        : Duration(milliseconds: 360 + (rank.clamp(1, 5) * 45)),
                    curve: Curves.easeOutCubic,
                    builder: (context, width, _) {
                      return Container(
                        height: 8,
                        width: width,
                        decoration: BoxDecoration(
                          color: isHighRisk ? AppColors.danger : AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
