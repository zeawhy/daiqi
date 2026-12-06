import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/models/pack_models.dart';
import '../../shared/services/audio_service.dart';
import '../../shared/services/haptic_service.dart';
import '../../shared/services/notification_service.dart';
import '../../shared/widgets/floating_pill_button.dart';
import '../pack/backpack_widget.dart';
import '../pack/item_card_widget.dart';

class OnboardingService {
  static const String _flagName = 'onboarding_completed.flag';
  static bool _completedMemory = false;

  static Future<bool> isCompleted() async {
    if (_completedMemory) return true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_flagName');
      final exists = await file.exists();
      if (exists) _completedMemory = true;
      return exists;
    } catch (_) {
      return _completedMemory;
    }
  }

  static Future<void> markCompleted() async {
    if (_completedMemory) return;
    _completedMemory = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_flagName');
      await file.writeAsString('1');
    } catch (_) {}
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final GlobalKey<BackpackWidgetState> _backpackKey = GlobalKey();
  final GlobalKey _backpackContainerKey = GlobalKey();

  late AnimationController _fingerController;
  late Animation<double> _fingerProgress;
  late Animation<double> _fingerOpacity;

  bool _isPacked = false;
  bool _isDone = false;
  bool _isFinishing = false;

  static const _keyItem = PackItemModel(
    listItemId: 'onboarding_key',
    globalItemId: 'g_key',
    name: '钥匙',
    emoji: '🔑',
    sortOrder: 0,
    isPacked: false,
    isHighRisk: false,
    isSkipped: false,
  );

  @override
  void initState() {
    super.initState();

    // Smooth "fade-in -> glide down -> fade-out" finger guide loop
    _fingerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat();

    _fingerProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fingerController,
        curve: const Interval(0.15, 0.80, curve: Curves.easeInOutCubic),
      ),
    );

    _fingerOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 56,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 26,
      ),
    ]).animate(_fingerController);
  }

  @override
  void dispose() {
    _fingerController.dispose();
    super.dispose();
  }

  void _onPackItem() {
    if (_isPacked) return;
    setState(() {
      _isPacked = true;
    });

    _fingerController.stop();

    HapticService.mediumImpact();
    AudioService.playRandomPop();
    _backpackKey.currentState?.triggerSquishBounce();

    // Trigger all-packed celebration after 300ms
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _backpackKey.currentState?.playAllPackedSequence(
        onZipperStart: () {
          AudioService.playZip();
          HapticService.success();
        },
        onCompleted: () {
          if (mounted) {
            setState(() {
              _isDone = true;
            });
          }
        },
      );
    });
  }

  Future<void> _finishOnboarding({bool skipPermission = false}) async {
    if (_isFinishing) return;
    _isFinishing = true;

    final wasCompleted = await OnboardingService.isCompleted();
    if (!skipPermission && !wasCompleted) {
      await NotificationService.requestPermission();
    }
    await OnboardingService.markCompleted();

    if (mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reducedMotion =
        ref.watch(reducedMotionProvider) || MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
      if (_fingerController.isAnimating) {
        _fingerController.stop();
      }
    } else if (!_isPacked && !_fingerController.isAnimating) {
      _fingerController.repeat();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 640;
            final double backpackH = compact ? 150.0 : 210.0;
            final double backpackW = backpackH * 200.0 / 240.0;
            // Fixed height guide zone so fading out the key card never causes the backpack to jump
            final double guideZoneH =
                (constraints.maxHeight * (compact ? 0.28 : 0.30)).clamp(148.0, 224.0);
            final double fingerTravel = (guideZoneH - 138.0).clamp(24.0, 88.0);

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24,
                vertical: compact ? 8 : 16,
              ),
              child: Column(
                children: [
                  // Top action bar: unified FloatingPillButton
                  SizedBox(
                    height: 44,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: AnimatedOpacity(
                        opacity: _isDone ? 0.0 : 1.0,
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: IgnorePointer(
                          ignoring: _isDone,
                          child: FloatingPillButton(
                            label: '跳过',
                            semanticsLabel: '跳过引导',
                            onTap: () {
                              HapticService.selection();
                              _finishOnboarding(skipPermission: true);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Brand Display Title (reuses DaiqiDisplay matching HomeScreen)
                  SizedBox(height: compact ? 2 : 8),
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
                  const SizedBox(height: 8),
                  Text(
                    _isDone ? '就是这样！出门前把东西都装进包里' : '试试把钥匙拖进包里',
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: _isDone ? AppColors.done : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 20,
                    child: AnimatedOpacity(
                      opacity: _isPacked ? 0.0 : 1.0,
                      duration: reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: Text(
                        '也可以直接轻点卡片装包',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Fixed-height card & guide zone (fades out in place so backpack stays rock-steady)
                  SizedBox(
                    height: guideZoneH,
                    child: IgnorePointer(
                      ignoring: _isPacked,
                      child: AnimatedOpacity(
                        opacity: _isPacked ? 0.0 : 1.0,
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        curve: Curves.easeOut,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Draggable<String>(
                              data: 'key',
                              feedback: const Material(
                                color: Colors.transparent,
                                child: SizedBox(
                                  width: 110,
                                  child: ItemCardWidget(
                                    item: _keyItem,
                                    isDragged: true,
                                  ),
                                ),
                              ),
                              childWhenDragging: const SizedBox(
                                width: 110,
                                child: ItemCardWidget(
                                  item: _keyItem,
                                  isPlaceholder: true,
                                ),
                              ),
                              child: Semantics(
                                button: true,
                                label: '把钥匙装进背包',
                                child: GestureDetector(
                                  onTap: _onPackItem,
                                  child: const SizedBox(
                                    width: 110,
                                    child: ItemCardWidget(item: _keyItem),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  // Subtle vertical dashed guide track
                                  Positioned(
                                    top: 6,
                                    bottom: 8,
                                    child: CustomPaint(
                                      size: const Size(2, double.infinity),
                                      painter: _VerticalDashedTrackPainter(
                                        color: AppColors.borderStrong
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                  ),
                                  if (!reducedMotion)
                                    AnimatedBuilder(
                                      animation: _fingerController,
                                      builder: (context, _) {
                                        return Opacity(
                                          opacity: _fingerOpacity.value.clamp(0.0, 1.0),
                                          child: Transform.translate(
                                            offset: Offset(
                                              0,
                                              _fingerProgress.value * fingerTravel,
                                            ),
                                            child: const Icon(
                                              Icons.touch_app_rounded,
                                              size: 32,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        );
                                      },
                                    )
                                  else
                                    const Padding(
                                      padding: EdgeInsets.only(top: 10),
                                      child: Icon(
                                        Icons.south_rounded,
                                        size: 26,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Backpack area (Drag Target — never shifts vertically)
                  DragTarget<String>(
                    key: _backpackContainerKey,
                    onAcceptWithDetails: (_) => _onPackItem(),
                    builder: (context, candidateData, rejectedData) {
                      return BackpackWidget(
                        key: _backpackKey,
                        progress: _isPacked ? 1.0 : 0.0,
                        isOpen: candidateData.isNotEmpty,
                        isDone: _isDone,
                        reducedMotion: reducedMotion,
                        width: backpackW,
                        height: backpackH,
                      );
                    },
                  ),
                  const Spacer(),

                  // "开始使用" button (fixed height container to prevent layout shift)
                  SizedBox(
                    width: double.infinity,
                    height: compact ? 52 : 62,
                    child: AnimatedOpacity(
                      opacity: _isDone ? 1.0 : 0.0,
                      duration: reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      child: IgnorePointer(
                        ignoring: !_isDone,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: double.infinity,
                            height: compact ? 48 : 54,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.done,
                                foregroundColor: AppColors.onDark,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: _finishOnboarding,
                              child: Text(
                                '开始使用',
                                style: textTheme.titleLarge?.copyWith(
                                  color: AppColors.onDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VerticalDashedTrackPainter extends CustomPainter {
  final Color color;

  const _VerticalDashedTrackPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const dash = 4.0;
    const gap = 5.0;
    double y = 0.0;
    while (y < size.height) {
      final endY = (y + dash).clamp(0.0, size.height);
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, endY),
        paint,
      );
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalDashedTrackPainter oldDelegate) =>
      oldDelegate.color != color;
}
