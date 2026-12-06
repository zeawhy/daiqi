import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../shared/services/audio_service.dart';
import '../../shared/services/haptic_service.dart';
import '../../shared/services/notification_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/brand_backpack_icon.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _sound = AudioService.enabled;
  bool _haptic = HapticService.enabled;
  bool _notificationGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final granted = await NotificationService.isPermissionGranted();
    if (mounted) {
      setState(() {
        _notificationGranted = granted;
      });
    }
  }

  Future<void> _requestNotification() async {
    HapticService.selection();
    final granted = await NotificationService.requestPermission();
    if (mounted) {
      setState(() {
        _notificationGranted = granted;
      });
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            granted ? '通知权限已开启' : '未获得通知权限，可在系统设置中开启',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showClearRecordsDialog() async {
    HapticService.selection();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text(
            '清除遗忘记录',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
          content: const Text(
            '确定要清除所有遗忘记录吗？排行榜和高危标记都将被重置，此操作无法撤销。',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('取消', style: TextStyle(color: AppColors.textSecondary)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('清除'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      HapticService.lightImpact();
      final checklistRepo = ref.read(checklistRepositoryProvider);
      await checklistRepo.clearAllForgotRecords();
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('已清除所有遗忘记录'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
      ),
    );
  }

  static const Widget _insetDivider = Divider(
    height: 1,
    indent: 70,
    endIndent: 16,
    color: AppColors.border,
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reducedMotion = ref.watch(reducedMotionProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: Feedback & Motion
            _buildSectionHeader(context, '交互与反馈'),
            AppCard(
              variant: AppCardVariant.primary,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.volume_up_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    title: Text('声音', style: textTheme.titleMedium),
                    subtitle: Text('放进背包、取出及拉链音效', style: textTheme.bodyMedium),
                    value: _sound,
                    onChanged: (val) {
                      HapticService.selection();
                      setState(() {
                        _sound = val;
                        AudioService.enabled = val;
                      });
                    },
                  ),
                  _insetDivider,
                  SwitchListTile(
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.vibration_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    title: Text('震动', style: textTheme.titleMedium),
                    subtitle: Text('拖动、吸附及装包触感反馈', style: textTheme.bodyMedium),
                    value: _haptic,
                    onChanged: (val) {
                      setState(() {
                        _haptic = val;
                        HapticService.enabled = val;
                      });
                      if (val) {
                        HapticService.selection();
                      }
                    },
                  ),
                  _insetDivider,
                  SwitchListTile(
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.motion_photos_off_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    title: Text('减少动效', style: textTheme.titleMedium),
                    subtitle: Text('开启后所有动画改为简单淡入淡出', style: textTheme.bodyMedium),
                    value: reducedMotion,
                    onChanged: (val) {
                      HapticService.selection();
                      ref.read(reducedMotionProvider.notifier).setReducedMotion(val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 2: Permissions & Onboarding
            _buildSectionHeader(context, '通知与引导'),
            AppCard(
              variant: AppCardVariant.primary,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    title: Text('通知权限', style: textTheme.titleMedium),
                    subtitle: Text(
                      _notificationGranted
                          ? '可按清单设定时间准时推送装包提醒'
                          : '未开启，可能无法在设定时间收到装包提醒',
                      style: textTheme.bodyMedium,
                    ),
                    trailing: _notificationGranted
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.doneLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.done,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '已开启',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.done,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : TextButton(
                            onPressed: _requestNotification,
                            child: const Text('去开启'),
                          ),
                    onTap: _notificationGranted ? null : _requestNotification,
                  ),
                  _insetDivider,
                  ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    title: Text('重新播放引导', style: textTheme.titleMedium),
                    subtitle: Text('查看首次装包操作互动演示', style: textTheme.bodyMedium),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () {
                      HapticService.selection();
                      context.push('/onboarding');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 3: Data Management
            _buildSectionHeader(context, '数据管理'),
            AppCard(
              variant: AppCardVariant.primary,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.dangerLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_sweep_rounded,
                    color: AppColors.danger,
                    size: 20,
                  ),
                ),
                title: Text(
                  '清除所有遗忘记录',
                  style: textTheme.titleMedium?.copyWith(color: AppColors.danger),
                ),
                subtitle: Text('清空所有遗忘记录与高危标记', style: textTheme.bodyMedium),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
                onTap: _showClearRecordsDialog,
              ),
            ),
            const SizedBox(height: 18),

            // Section 4: About
            _buildSectionHeader(context, '关于'),
            AppCard(
              variant: AppCardVariant.primary,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.secondaryBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const BrandBackpackIcon(
                    size: 20,
                    showCheck: true,
                    strokeWidth: 1.7,
                    strokeColor: AppColors.textPrimary,
                    checkColor: AppColors.done,
                  ),
                ),
                title: Text('关于「带齐了」', style: textTheme.titleMedium),
                subtitle: Text('出门前 30 秒，确认带齐', style: textTheme.bodyMedium),
                trailing: Text(
                  'v1.0.0',
                  style: textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
