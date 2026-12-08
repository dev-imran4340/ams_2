import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../controller/index_controller.dart';
import '../../model/nav_tab_model.dart';

/// iOS 26 Liquid Glass style floating bottom navigation bar with:
/// - Soft full-bottom-edge blur (including the safe-area padding below the pill)
/// - Light frosted glass pill (`sigma: 7`)
/// - Draggable clear-glass lens rendered beneath the crisp tab icons/labels
///   so the active icon & text never look washed out.
class FloatingBottomNavBar extends StatefulWidget {
  const FloatingBottomNavBar({super.key});

  @override
  State<FloatingBottomNavBar> createState() => _FloatingBottomNavBarState();
}

class _FloatingBottomNavBarState extends State<FloatingBottomNavBar> {
  late final IndexController _controller;

  bool _isDragging = false;
  double _dragPositionIndex = 0.0;
  int _lastHapticIndex = -1;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<IndexController>();
    _dragPositionIndex = _controller.currentIndex.value.toDouble();
  }

  void _handleDragUpdate(
    Offset localPosition,
    double totalWidth,
    int tabCount,
  ) {
    if (tabCount <= 0 || totalWidth <= 0) return;
    final tabWidth = totalWidth / tabCount;
    final rawIndex = (localPosition.dx / tabWidth) - 0.5;
    final clamped = rawIndex.clamp(0.0, (tabCount - 1).toDouble());
    final hoveredIndex = clamped.round();

    if (hoveredIndex != _lastHapticIndex) {
      _lastHapticIndex = hoveredIndex;
      HapticFeedback.selectionClick();
    }

    setState(() {
      _isDragging = true;
      _dragPositionIndex = clamped;
    });
  }

  void _handleDragEnd(int tabCount) {
    if (tabCount <= 0) return;
    final targetIndex = _dragPositionIndex.round().clamp(0, tabCount - 1);
    setState(() {
      _isDragging = false;
      _dragPositionIndex = targetIndex.toDouble();
      _lastHapticIndex = -1;
    });
    if (_controller.currentIndex.value != targetIndex) {
      HapticFeedback.lightImpact();
      _controller.changeTab(targetIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tabs = _controller.navTabs;
      if (tabs.isEmpty) return const SizedBox.shrink();

      final safeIndex = _controller.currentIndex.value.clamp(0, tabs.length - 1);
      final double activeLensIndex =
          _isDragging ? _dragPositionIndex : safeIndex.toDouble();
      final int highlightedIndex =
          _isDragging ? _dragPositionIndex.round().clamp(0, tabs.length - 1) : safeIndex;

      return ClipRect(
        child: BackdropFilter(
          // Subtle blur across the entire bottom strip (including area below the pill)
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.backgroundColor.withValues(alpha: 0.0),
                  AppColors.backgroundColor.withValues(alpha: 0.42),
                ],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 8.h),
                child: SizedBox(
                  height: 62.h,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final totalWidth = constraints.maxWidth;
                      final innerHorizontalPad = 5.w;
                      final trackWidth = totalWidth - (innerHorizontalPad * 2);
                      final tabWidth = trackWidth / tabs.length;
                      final lensLeft = innerHorizontalPad +
                          (activeLensIndex * tabWidth)
                              .clamp(0.0, trackWidth - tabWidth);

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (d) => _handleDragUpdate(
                          d.localPosition,
                          totalWidth,
                          tabs.length,
                        ),
                        onHorizontalDragUpdate: (d) => _handleDragUpdate(
                          d.localPosition,
                          totalWidth,
                          tabs.length,
                        ),
                        onHorizontalDragEnd: (_) => _handleDragEnd(tabs.length),
                        onHorizontalDragCancel: () =>
                            _handleDragEnd(tabs.length),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // 1. Light Frosted Glass Pill Background
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(32.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.07),
                                      blurRadius: 16.r,
                                      blurStyle: BlurStyle.outer,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(32.r),
                                  child: BackdropFilter(
                                    filter:
                                        ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            AppColors.white
                                                .withValues(alpha: 0.22),
                                            AppColors.white
                                                .withValues(alpha: 0.10),
                                          ],
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(32.r),
                                        border: Border.all(
                                          color: AppColors.white
                                              .withValues(alpha: 0.80),
                                          width: 1.1.w,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 2. Pure Clear-Glass Draggable Lens (underneath icons so icons stay crisp)
                            AnimatedPositioned(
                              duration: _isDragging
                                  ? Duration.zero
                                  : const Duration(milliseconds: 280),
                              curve: Curves.easeOutBack,
                              left: lensLeft,
                              top: _isDragging ? -6.h : 5.h,
                              bottom: _isDragging ? -6.h : 5.h,
                              width: tabWidth,
                              child: IgnorePointer(
                                child: Container(
                                  margin: EdgeInsets.symmetric(
                                    horizontal: _isDragging ? 0 : 2.w,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      _isDragging ? 32.r : 27.r,
                                    ),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: _isDragging
                                          ? [
                                              AppColors.white
                                                  .withValues(alpha: 0.34),
                                              AppColors.white
                                                  .withValues(alpha: 0.12),
                                              AppColors.white
                                                  .withValues(alpha: 0.26),
                                            ]
                                          : [
                                              AppColors.white
                                                  .withValues(alpha: 0.58),
                                              AppColors.white
                                                  .withValues(alpha: 0.34),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: AppColors.white.withValues(
                                        alpha: _isDragging ? 0.95 : 0.88,
                                      ),
                                      width: _isDragging ? 1.6.w : 1.0.w,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.black.withValues(
                                          alpha: _isDragging ? 0.08 : 0.04,
                                        ),
                                        blurRadius: _isDragging ? 12.r : 6.r,
                                        blurStyle: BlurStyle.outer,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // 3. Crisp Tab Items Row (above lens -> full contrast)
                            Positioned.fill(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: innerHorizontalPad,
                                  vertical: 5.h,
                                ),
                                child: Row(
                                  children: List.generate(tabs.length, (index) {
                                    final tab = tabs[index];
                                    final isSelected = highlightedIndex == index;
                                    final hasBadge =
                                        tab.hasBadge?.call() ?? false;
                                    final badgeCount =
                                        tab.badgeCount?.call() ?? 0;

                                    return Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          if (safeIndex != index) {
                                            HapticFeedback.selectionClick();
                                            _controller.changeTab(index);
                                          }
                                        },
                                        child: AnimatedScale(
                                          scale: (_isDragging && isSelected)
                                              ? 1.08
                                              : 1.0,
                                          duration:
                                              const Duration(milliseconds: 140),
                                          child: _buildTabItem(
                                            tab: tab,
                                            isSelected: isSelected,
                                            hasBadge: hasBadge,
                                            badgeCount: badgeCount,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildTabItem({
    required DynamicNavTab tab,
    required bool isSelected,
    required bool hasBadge,
    required int badgeCount,
  }) {
    final activeColor = AppColors.secondary;
    final inactiveColor = AppColors.textColor.withValues(alpha: 0.72);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              tab.icon,
              size: 21.sp,
              color: isSelected ? activeColor : inactiveColor,
            ),
            if (hasBadge)
              Positioned(
                top: -3.r,
                right: -6.r,
                child: Container(
                  padding: badgeCount > 0
                      ? EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.h)
                      : null,
                  width: badgeCount > 0 ? null : 7.r,
                  height: badgeCount > 0 ? null : 7.r,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius:
                        badgeCount > 0 ? BorderRadius.circular(6.r) : null,
                    shape:
                        badgeCount > 0 ? BoxShape.rectangle : BoxShape.circle,
                    border: Border.all(
                      color: AppColors.white,
                      width: 1.2.w,
                    ),
                  ),
                  child: badgeCount > 0
                      ? Text(
                          badgeCount > 99 ? '99+' : badgeCount.toString(),
                          style: AppTextStyles.text10.copyWith(
                            color: AppColors.white,
                            fontSize: 8.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
              ),
          ],
        ),
        SizedBox(height: 2.h),
        Text(
          tab.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.text10.copyWith(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? activeColor : inactiveColor,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}
