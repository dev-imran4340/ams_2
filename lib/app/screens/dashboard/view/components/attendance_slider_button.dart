import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/app_spaces.dart';
import '../../../../core/utils/app_text_styles.dart';
import '../../controller/dashboard_controller.dart';

class AttendanceSliderButton extends StatefulWidget {
  const AttendanceSliderButton({super.key});

  @override
  State<AttendanceSliderButton> createState() => _AttendanceSliderButtonState();
}

class _AttendanceSliderButtonState extends State<AttendanceSliderButton>
    with SingleTickerProviderStateMixin {
  final DashboardController controller = Get.find<DashboardController>();

  double _dragPosition = 0.0;
  bool _isSliderSubmitting = false;
  late AnimationController _animController;
  late Animation<double> _resetAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _resetSlider() {
    if (!mounted) return;
    _resetAnimation = Tween<double>(begin: _dragPosition, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    )..addListener(() {
        if (!mounted) return;
        setState(() {
          _dragPosition = _resetAnimation.value;
        });
      });
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double trackWidth = constraints.maxWidth;
        final double buttonHeight = 52.h;
        final double thumbSize = buttonHeight - 8.h;
        final double maxDrag = trackWidth - thumbSize - 8.w;

        return Obx(() {
          final today = controller.dashboardData.value?.todayAttendance;
          final isCheckedIn = today?.isCheckedIn ?? false;
          final isOnBreak = today?.isOnBreak ?? false;
          final isPunching = controller.isPunching.value;
          final isBreakLoading = controller.isBreakLoading.value;
          final isBusy = isPunching || isBreakLoading || _isSliderSubmitting;

          // When user is on break, the slider switches to Break Out (End Break).
          // Once break ends, it automatically reverts to Check Out.
          final bool canPunch = isOnBreak
              ? (today?.canEndBreak ?? false)
              : (isCheckedIn
                  ? (today?.canCheckOut ?? false)
                  : (today?.canCheckIn ?? false));

          final Color activeColor = !canPunch
              ? AppColors.subTextColor
              : (isOnBreak
                  ? AppColors.warning
                  : (isCheckedIn ? AppColors.absentColor : AppColors.secondary));
          final Color trackColor = !canPunch
              ? AppColors.subTextColor.withValues(alpha: 0.08)
              : (isOnBreak
                  ? AppColors.warning.withValues(alpha: 0.12)
                  : (isCheckedIn
                      ? AppColors.absentColor.withValues(alpha: 0.08)
                      : AppColors.liteSecondary.withValues(alpha: 0.3)));
          final String labelText = !canPunch
              ? (isOnBreak
                  ? 'End Break Disabled'
                  : (isCheckedIn ? 'Check Out Disabled' : 'Check In Disabled'))
              : (isOnBreak
                  ? 'Swipe to End Break'
                  : (isCheckedIn ? 'Swipe to Check Out' : 'Swipe to Check In'));
          final IconData thumbIcon = !canPunch
              ? Icons.lock_outline_rounded
              : (isOnBreak
                  ? Icons.play_arrow_rounded
                  : (isCheckedIn ? Icons.logout_rounded : Icons.login_rounded));

          return Opacity(
            opacity: canPunch ? 1.0 : 0.5,
            child: Container(
              width: trackWidth,
              height: buttonHeight,
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(26.r),
                border: Border.all(
                  color: activeColor.withValues(alpha: canPunch ? 0.3 : 0.15),
                  width: 1.2.w,
                ),
                boxShadow: canPunch
                    ? [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.06),
                          blurRadius: 12.r,
                          offset: Offset(0, 3.h),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Centered Hint Text with Directional Chevrons
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          labelText,
                          style: AppTextStyles.text14.copyWith(
                            fontWeight: FontWeight.bold,
                            color: !canPunch
                                ? AppColors.subTextColor
                                : (isOnBreak
                                    ? AppColors.amberDark
                                    : (isCheckedIn
                                        ? AppColors.absentColor
                                        : AppColors.textColor)),
                            letterSpacing: 0.4,
                          ),
                        ),
                        if (canPunch) ...[
                          AppSpaces.hSpace8,
                          Icon(
                            Icons.keyboard_double_arrow_right_rounded,
                            size: 18.sp,
                            color: activeColor.withValues(alpha: 0.7),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Drag Thumb Pill
                  Positioned(
                    left: 4.w + _dragPosition,
                    child: GestureDetector(
                      onTap: () {
                        if (!canPunch) {
                          HapticFeedback.lightImpact();
                          final refusal = isOnBreak
                              ? (today?.refusals['break_end']?.message ??
                                  'Ending break is not allowed right now.')
                              : (isCheckedIn
                                  ? (today?.refusals['out']?.message ??
                                      'Check-out is not allowed right now.')
                                  : (today?.refusals['in']?.message ??
                                      'Check-in is not allowed right now.'));
                          Get.snackbar(
                            'Action Disabled',
                            refusal,
                            snackPosition: SnackPosition.BOTTOM,
                            backgroundColor: AppColors.primary,
                            colorText: Colors.white,
                            margin: EdgeInsets.all(12.w),
                            borderRadius: 12.r,
                            duration: const Duration(seconds: 3),
                          );
                        }
                      },
                      onHorizontalDragUpdate: (details) {
                        if (!canPunch || isBusy || controller.isLoading.value) return;
                        setState(() {
                          _dragPosition = (_dragPosition + details.delta.dx)
                              .clamp(0.0, maxDrag);
                        });
                      },
                      onHorizontalDragEnd: (details) async {
                        if (!canPunch || isBusy || controller.isLoading.value) return;
                        if (_dragPosition >= maxDrag * 0.75) {
                          setState(() {
                            _dragPosition = maxDrag;
                            _isSliderSubmitting = true;
                          });
                          try {
                            if (isOnBreak) {
                              await controller.handleBreakAction();
                            } else {
                              await controller.handlePunchAction();
                            }
                          } finally {
                            if (mounted) {
                              setState(() {
                                _isSliderSubmitting = false;
                              });
                            }
                            _resetSlider();
                          }
                        } else {
                          _resetSlider();
                        }
                      },
                      child: Container(
                        width: thumbSize,
                        height: thumbSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: isOnBreak
                                ? [
                                    AppColors.warning,
                                    AppColors.amberDark,
                                  ]
                                : (isCheckedIn
                                    ? [
                                        AppColors.absentColor,
                                        AppColors.error,
                                      ]
                                    : [
                                        AppColors.secondary,
                                        AppColors.primary,
                                      ]),
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: activeColor.withValues(alpha: 0.35),
                              blurRadius: 10.r,
                              offset: Offset(0, 3.h),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _isSliderSubmitting
                              ? SizedBox(
                                  width: 18.r,
                                  height: 18.r,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2.w,
                                    color: AppColors.white,
                                  ),
                                )
                              : Icon(
                                  thumbIcon,
                                  color: AppColors.white,
                                  size: 20.sp,
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}

