import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/models/pack_models.dart';
import '../../shared/services/haptic_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/brand_backpack_icon.dart';
import '../../shared/widgets/dashed_border.dart';
import '../../shared/widgets/empty_state_card.dart';
import '../onboarding/onboarding_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  /// 动态主卡四级优先级选择：
  /// 1. 未完成的进行中会话 > 2. 提醒时间最近的清单 > 3. 上次用过的清单 > 4. 预设清单回退
  static ChecklistSummaryModel? selectHeroChecklist(
    List<ChecklistSummaryModel> checklists,
    DateTime now,
  ) {
    if (checklists.isEmpty) return null;

    // 1. 未完成的进行中会话
    final unfinished = checklists.where((c) => c.hasUnfinishedActiveSession).toList();
    if (unfinished.isNotEmpty) {
      unfinished.sort((a, b) => b.activeSessionStartedAt!.compareTo(a.activeSessionStartedAt!));
      return unfinished.first;
    }

    // 2. 提醒时间最近的清单（24 小时内有效提醒）
    final withReminder = <({ChecklistSummaryModel model, Duration delay})>[];
    for (final c in checklists) {
      final delay = c.nextReminderDelay(now);
      if (delay != null && delay <= const Duration(hours: 24)) {
        withReminder.add((model: c, delay: delay));
      }
    }
    if (withReminder.isNotEmpty) {
      withReminder.sort((a, b) => a.delay.compareTo(b.delay));
      return withReminder.first.model;
    }

    // 3. 上次用过的清单
    final used = checklists.where((c) => c.lastUsedAt != null).toList();
    if (used.isNotEmpty) {
      used.sort((a, b) => b.lastUsedAt!.compareTo(a.lastUsedAt!));
      return used.first;
    }

    // 4. 预设清单回退
    return checklists.where((c) => c.isPreset).firstOrNull ?? checklists.first;
  }

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const AssetImage _headerBackdropAsset =
      AssetImage('assets/images/home_header_bg.webp');

  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);
  bool _didPrecacheHeader = false;

  @override
  void initState() {
    super.initState();
    // Ensure preset checklist is initialized on startup
    ref.read(checklistRepositoryProvider).ensurePresetChecklist();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstLaunch();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrecacheHeader) {
      _didPrecacheHeader = true;
      precacheImage(_headerBackdropAsset, context);
    }
  }

  @override
  void dispose() {
    _scrollOffset.dispose();
    super.dispose();
  }

  Future<void> _checkFirstLaunch() async {
    final completed = await OnboardingService.isCompleted();
    if (!completed && mounted) {
      context.push('/onboarding');
    }
  }

  String _formatWeekdaySubtitle() {
    final now = DateTime.now();
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final weekdayStr = weekdays[now.weekday - 1];
    final dateStr = DateFormat('M月d日').format(now);
    return '$dateStr $weekdayStr';
  }

  String _greetingBadgeText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return '早安 · 出门前 30 秒确认带齐';
    if (hour < 18) return '午安 · 拖进背包再出发';
    return '晚安 · 随身物品别落下';
  }

  @override
  Widget build(BuildContext context) {
    final checklistsAsync = ref.watch(allChecklistsStreamProvider);
    final textTheme = Theme.of(context).textTheme;
    final reducedMotion =
        ref.watch(reducedMotionProvider) || MediaQuery.disableAnimationsOf(context);

    final double topInset = MediaQuery.paddingOf(context).top;
    final double backdropHeight = (topInset + 196.0).clamp(215.0, 280.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightSystemUiOverlayStyle,
      child: Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 0. Illustrated Warm Morning Masthead Backdrop (从屏幕物理最顶部向下延伸覆盖顶栏)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: backdropHeight,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ValueListenableBuilder<double>(
                  valueListenable: _scrollOffset,
                  builder: (context, offset, child) {
                    final fade = (1.0 - (offset / 160.0)).clamp(0.0, 1.0);
                    final translateY = reducedMotion ? -offset : -offset * 0.45;
                    if (fade <= 0.0) return const SizedBox.shrink();
                    return Transform.translate(
                      offset: Offset(0, translateY),
                      child: Opacity(
                        opacity: fade,
                        child: child,
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                    child: Container(
                      key: const ValueKey('home_masthead_backdrop'),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.headerBackdropTop,
                            AppColors.headerBackdropBottom,
                          ],
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Native water-gouache morning sunbeam & olive foliage backdrop
                          Image(
                            key: const ValueKey('home_masthead_bg_image'),
                            image: _headerBackdropAsset,
                            fit: BoxFit.cover,
                            alignment: Alignment.topRight,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          ),
                          // Top-right Santorini warm sun glow accent
                          Positioned(
                            top: -20,
                            right: -20,
                            width: 280,
                            height: 280,
                            child: Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    AppColors.headerSunGlow,
                                    AppColors.headerSunGlowEnd,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Left readability scrim: guarantees crisp text contrast across all viewport widths
                          const DecoratedBox(
                            key: ValueKey('home_masthead_readability_scrim'),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                stops: [0.0, 0.44, 0.68],
                                colors: [
                                  AppColors.headerScrimStart,
                                  AppColors.headerScrimMid,
                                  AppColors.headerScrimEnd,
                                ],
                              ),
                            ),
                          ),
                          // Bottom seamless fade into page background (#F5F5F4)
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.0, 0.68, 1.0],
                                colors: [
                                  AppColors.headerFadeStart,
                                  AppColors.headerFadeMid,
                                  AppColors.background,
                                ],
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
          SafeArea(
            child: checklistsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppCard(
                variant: AppCardVariant.primary,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '加载清单失败，请重试',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        HapticService.selection();
                        ref.invalidate(allChecklistsStreamProvider);
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('重试'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (checklists) {
            final now = DateTime.now();
            final heroList = HomeScreen.selectHeroChecklist(checklists, now);
            final otherLists =
                checklists.where((c) => c.id != heroList?.id).toList();
            final customLists = checklists.where((c) => !c.isPreset).toList();

            return NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.axis == Axis.vertical) {
                  final clamped = notification.metrics.pixels.clamp(0.0, 220.0);
                  if ((_scrollOffset.value - clamped).abs() > 0.5) {
                    _scrollOffset.value = clamped;
                  }
                }
                return false;
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // 1. Dynamic Header (带齐了 + 日期 + 纯白状态圆点问候胶囊)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  key: const ValueKey('home_greeting_pill'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.glassSurface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.glassBorder,
                                      width: 1.0,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: AppColors.shadowMedium,
                                        blurRadius: 12,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: AppColors.doneAccent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _greetingBadgeText(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.labelSmall?.copyWith(
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  '带齐了',
                                  style: TextStyle(
                                    fontFamily: AppTheme.homeDisplayFontFamily,
                                    fontFamilyFallback: [
                                      'HarmonyOS Sans SC',
                                      'MiSans',
                                      'PingFang SC',
                                      'Source Han Sans SC',
                                      'Noto Sans CJK SC',
                                      'sans-serif',
                                    ],
                                    fontSize: 34,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 1.6,
                                    height: 1.15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatWeekdaySubtitle(),
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Static quick-create checklist button (replaces redundant floating MiniBackpack)
                          Semantics(
                            button: true,
                            label: '新建清单',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticService.lightImpact();
                                context.push('/editor');
                              },
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.glassSurface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.border,
                                        width: 0.5,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: AppColors.shadowSoft,
                                          blurRadius: 14,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.add_rounded,
                                      size: 24,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 2. Dynamic Hero Shortcut Card
                if (heroList != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: _buildHeroCard(heroList, now, reducedMotion),
                    ),
                  ),

                // 3. Subtitle "其他清单" / "我的清单" (badge matches actually rendered list count)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              (heroList != null && !heroList.isPreset && otherLists.isNotEmpty)
                                  ? '其他清单'
                                  : '我的清单',
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${otherLists.length}',
                                style: textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (customLists.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.touch_app_rounded,
                                  size: 14,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    '点 ⋯ 或长按管理',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // 4. Checklists List
                if (otherLists.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: EmptyStateCard(
                        title: '还没有自建清单',
                        subtitle: '创建通勤、健身或差旅清单，出门不再慌张',
                        showCheck: true,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = otherLists[index];
                          return _StaggeredCardWrapper(
                            index: index,
                            reducedMotion: reducedMotion,
                            child: _buildChecklistCard(item, reducedMotion, index: index),
                          );
                        },
                        childCount: otherLists.length,
                      ),
                    ),
                  ),

                // 5. Dashed "＋ 新建清单" button (extra bottom padding for floating nav bar)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                    child: _buildNewChecklistButton(reducedMotion),
                  ),
                ),
              ],
            ),
          );
          },
        ),
      ),
        ],
      ),
      ),
    );
  }

  Widget _buildHeroCard(ChecklistSummaryModel hero, DateTime now, bool reducedMotion) {
    final textTheme = Theme.of(context).textTheme;
    final items = hero.itemNames.isNotEmpty
        ? hero.itemNames
        : const ['身份证', '手机', '钥匙', '钱包'];
    final percent = (hero.progress.clamp(0.0, 1.0) * 100).round();
    final reminderDelay = hero.nextReminderDelay(now);
    final bool isReminderStatus =
        !hero.hasUnfinishedActiveSession &&
            reminderDelay != null &&
            reminderDelay <= const Duration(hours: 24);
    final String statusLabel;
    if (hero.hasUnfinishedActiveSession) {
      statusLabel = '进行中 · 已装 $percent%';
    } else if (isReminderStatus) {
      statusLabel = '${hero.reminderTime} 提醒';
    } else if (hero.lastUsedAt != null && !hero.isPreset) {
      statusLabel = '上次使用';
    } else {
      statusLabel = '经典口诀';
    }

    final String ctaText = hero.hasUnfinishedActiveSession
        ? '继续装包（还差 ${hero.remainingCount} 件）'
        : '开始装包';

    return _PressableScale(
      reducedMotion: reducedMotion,
      onTap: () => context.push('/pack/${hero.id}'),
      onLongPress: hero.isPreset ? null : () => _showCardMenu(hero),
      child: AppCard(
        variant: AppCardVariant.primary,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: hero.hasUnfinishedActiveSession
                        ? AppColors.orangeLight
                        : AppColors.secondaryBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: ChecklistAvatar(
                    emoji: hero.emoji,
                    size: 28,
                    strokeWidth: 2.0,
                    strokeColor: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: Text(
                              hero.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineMedium,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: hero.hasUnfinishedActiveSession
                                  ? AppColors.orangeLight
                                  : AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isReminderStatus) ...[
                                  const Icon(
                                    Icons.alarm_rounded,
                                    size: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 3),
                                ],
                                Text(
                                  statusLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: hero.hasUnfinishedActiveSession
                                        ? AppColors.orange
                                        : AppColors.textSecondary,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hero.highRiskCount > 0)
                            Container(
                              key: const ValueKey('hero_high_risk_badge'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.dangerLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.bolt_rounded,
                                    size: 12,
                                    color: AppColors.danger,
                                  ),
                                  Text(
                                    '${hero.highRiskCount} 高危',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.danger,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          ...items.take(4).map((name) {
                            return ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 112),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          }),
                          if (items.length > 4)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '+${items.length - 4}',
                                style: textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!hero.isPreset) ...[
                  const SizedBox(width: 4),
                  Semantics(
                    button: true,
                    label: '管理清单 ${hero.name}',
                    child: GestureDetector(
                      key: ValueKey('checklist_more_${hero.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _showCardMenu(hero),
                      child: SizedBox(
                        width: 44,
                        height: 48,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.more_horiz_rounded,
                              color: AppColors.textSecondary,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (hero.hasUnfinishedActiveSession && hero.progress > 0) ...[
              const SizedBox(height: 14),
              ClipRRect(
                key: const ValueKey('hero_progress_bar'),
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: hero.progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: AppColors.secondaryBg,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ] else
              const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onDark,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onPressed: () {
                  HapticService.lightImpact();
                  context.push('/pack/${hero.id}');
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        ctaText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.onDark,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward_rounded, size: 17),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistCard(
    ChecklistSummaryModel item,
    bool reducedMotion, {
    int index = 0,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final hasReminder = item.reminderEnabled && item.reminderTime != null;
    final percent = (item.progress.clamp(0.0, 1.0) * 100).round();
    final isCompleted = item.progress >= 1.0;
    final isInProgress = percent > 0 && !isCompleted;

    // Restrained warm stone for normal lists; reserve color for completed / in-progress / high-risk
    final Color iconCircleColor;
    if (isCompleted) {
      iconCircleColor = AppColors.doneLight;
    } else if (isInProgress) {
      iconCircleColor = AppColors.orangeLight;
    } else {
      iconCircleColor = AppColors.secondaryBg;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _PressableScale(
        reducedMotion: reducedMotion,
        onTap: () => context.push('/pack/${item.id}'),
        onLongPress: item.isPreset ? null : () => _showCardMenu(item),
        child: AppCard(
          variant: AppCardVariant.secondary,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: iconCircleColor,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: ChecklistAvatar(
                      emoji: item.emoji,
                      size: 22,
                      strokeWidth: 2.0,
                      strokeColor: isCompleted ? AppColors.done : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '共 ${item.totalCount} 件',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  if (hasReminder) ...[
                                    Text(
                                      ' · ',
                                      style: textTheme.bodyMedium,
                                    ),
                                    const Icon(
                                      Icons.alarm_rounded,
                                      size: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: Text(
                                        item.reminderTime!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyMedium?.copyWith(
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (percent > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isCompleted
                                      ? AppColors.doneLight
                                      : AppColors.orangeLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  isCompleted ? '已带齐' : '已装 $percent%',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                    color: isCompleted
                                        ? AppColors.done
                                        : AppColors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (item.highRiskCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 13,
                            color: AppColors.danger,
                          ),
                          Text(
                            '${item.highRiskCount} 高危',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.danger,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 4),
                  // Unified 34dp visual circle anchored to right edge (with 48dp hit target for actions)
                  if (item.isPreset)
                    SizedBox(
                      width: 44,
                      height: 48,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.background,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                            size: 18,
                          ),
                        ),
                      ),
                    )
                  else
                    Semantics(
                      button: true,
                      label: '管理清单 ${item.name}',
                      child: GestureDetector(
                        key: ValueKey('checklist_more_${item.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showCardMenu(item),
                        child: SizedBox(
                          width: 44,
                          height: 48,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: AppColors.background,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.more_horiz_rounded,
                                color: AppColors.textSecondary,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (item.progress > 0 && item.progress < 1.0) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: item.progress.clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: AppColors.secondaryBg,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNewChecklistButton(bool reducedMotion) {
    return _PressableScale(
      reducedMotion: reducedMotion,
      onTap: () => context.push('/editor'),
      child: CustomPaint(
        painter: DashedBorderPainter(
          color: AppColors.borderStrong,
          strokeWidth: 1.4,
          radius: 24.0,
        ),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.card.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: AppColors.textPrimary, size: 20),
              SizedBox(width: 6),
              Text(
                '新建专属清单',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCardMenu(ChecklistSummaryModel item) {
    HapticService.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: ChecklistAvatar(
                      emoji: item.emoji,
                      size: 22,
                      strokeWidth: 2.0,
                      strokeColor: AppColors.primary,
                    ),
                  ),
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      letterSpacing: 0.3,
                      height: 1.35,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '共 ${item.totalCount} 件物品',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const Divider(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    '立即开始装包',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    HapticService.lightImpact();
                    context.push('/pack/${item.id}');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text('编辑'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push('/editor/${item.id}');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.content_copy_rounded),
                  title: const Text('复制'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    HapticService.lightImpact();
                    final repo = ref.read(checklistRepositoryProvider);
                    await repo.duplicateChecklist(item.id);
                    if (!mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(content: Text('已复制「${item.name}」')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_rounded, color: AppColors.danger),
                  title: const Text(
                    '删除',
                    style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w500),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDelete(item);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(ChecklistSummaryModel item) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text(
            '删除清单',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          content: Text('确定要删除「${item.name}」吗？清单内物品和记录将被移除。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('取消', style: TextStyle(color: AppColors.textSecondary)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () async {
                Navigator.of(dialogCtx).pop();
                HapticService.lightImpact();
                final repo = ref.read(checklistRepositoryProvider);
                await repo.deleteChecklist(item.id);
                if (!mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  SnackBar(content: Text('已删除「${item.name}」')),
                );
              },
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
  }
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool reducedMotion;

  const _PressableScale({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.reducedMotion = false,
  });

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticService.lightImpact();
        widget.onTap?.call();
      },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: (!widget.reducedMotion && _pressed) ? 0.97 : 1.0,
        duration: widget.reducedMotion ? Duration.zero : const Duration(milliseconds: 140),
        curve: widget.reducedMotion ? Curves.linear : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _StaggeredCardWrapper extends StatelessWidget {
  final int index;
  final Widget child;
  final bool reducedMotion;

  const _StaggeredCardWrapper({
    required this.index,
    required this.child,
    this.reducedMotion = false,
  });

  @override
  Widget build(BuildContext context) {
    if (reducedMotion) return child;
    final durationMs = 260 + (index.clamp(0, 6) * 55);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * 16),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
