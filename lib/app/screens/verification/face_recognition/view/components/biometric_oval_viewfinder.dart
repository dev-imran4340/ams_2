import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../../core/utils/app_colors.dart';
import '../../../../../core/utils/app_spaces.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../controller/face_recognition_controller.dart';

class BiometricOvalViewfinder extends GetView<FaceRecognitionController> {
  const BiometricOvalViewfinder({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;
        final mediaPadding = MediaQuery.of(context).padding;

        // Reserve space for the top header and bottom telemetry card so the oval
        // and guidance pill never overlap or hide behind them on small devices.
        final topSafe = mediaPadding.top + 72.h;
        final bottomSafe = mediaPadding.bottom + 200.h;
        final availableH = (screenH - topSafe - bottomSafe).clamp(220.h, 420.h);

        final ovalHeight = (availableH * 0.74).clamp(180.h, 290.h);
        final ovalWidth = (ovalHeight * 0.83).clamp(150.w, 250.w);

        final centerX = screenW / 2;
        final centerY = topSafe + (ovalHeight / 2) + 8.h;

        final ovalRect = Rect.fromCenter(
          center: Offset(centerX, centerY),
          width: ovalWidth,
          height: ovalHeight,
        );

        return Stack(
          children: [
            // 1. Cinematic Oval Cutout Mask (Deep Navy Vignette for High-Contrast Biometrics)
            Positioned.fill(
              child: CustomPaint(
                painter: _OvalCutoutOverlayPainter(
                  ovalRect: ovalRect,
                  overlayColor: AppColors.primary.withValues(alpha: 0.55),
                ),
              ),
            ),

            // 2. Concentric Animated Pulsing Radar Rings
            Obx(() {
              if (controller.isMatchSuccess.value) {
                return const SizedBox.shrink();
              }

              return AnimatedBuilder(
                animation: controller.pulseAnimation,
                builder: (context, child) {
                  final scale = controller.pulseAnimation.value;
                  final ringWidth = ovalWidth * scale + 24.w;
                  final ringHeight = ovalHeight * scale + 24.h;

                  return Positioned(
                    left: centerX - (ringWidth / 2),
                    top: centerY - (ringHeight / 2),
                    width: ringWidth,
                    height: ringHeight,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(
                          Radius.elliptical(ringWidth / 2, ringHeight / 2),
                        ),
                        border: Border.all(
                          color: AppColors.secondary.withValues(
                            alpha: (0.15 * (1.15 - scale)).clamp(0.06, 0.4),
                          ),
                          width: 1.5.w,
                        ),
                      ),
                    ),
                  );
                },
              );
            }),

            // 3. Main Oval Viewfinder Interior & Live Camera Feed
            Positioned.fromRect(
              rect: ovalRect,
              child: Obx(() {
                final isSuccess = controller.isMatchSuccess.value;
                final isPassed = controller.isAllChecksPassed.value;
                final hasFace = controller.checkResult.value.faceCount > 0;

                final Color borderColor;
                if (isSuccess) {
                  borderColor = AppColors.success;
                } else if (isPassed) {
                  borderColor = AppColors.secondary;
                } else if (hasFace) {
                  borderColor = AppColors.warning;
                } else {
                  borderColor = AppColors.liteSecondary.withValues(alpha: 0.5);
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(ovalWidth / 2, ovalHeight / 2),
                    ),
                    border: Border.all(
                      color: borderColor,
                      width: isSuccess ? 3.5.w : (isPassed ? 3.0.w : 2.0.w),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: borderColor.withValues(
                          alpha: isSuccess ? 0.5 : 0.25,
                        ),
                        blurRadius: isSuccess ? 24.r : 16.r,
                        spreadRadius: isSuccess ? 3.r : 1.r,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(
                      Radius.elliptical(ovalWidth / 2, ovalHeight / 2),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Live Camera Feed if Hardware Initialized, else ambient fallback
                        Positioned.fill(
                          child:
                              controller.isCameraInitialized.value &&
                                  controller.cameraController != null &&
                                  controller
                                      .cameraController!
                                      .value
                                      .isInitialized
                              ? FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width:
                                        controller
                                            .cameraController!
                                            .value
                                            .previewSize
                                            ?.height ??
                                        ovalWidth,
                                    height:
                                        controller
                                            .cameraController!
                                            .value
                                            .previewSize
                                            ?.width ??
                                        ovalHeight,
                                    child: CameraPreview(
                                      controller.cameraController!,
                                    ),
                                  ),
                                )
                              : Container(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        AppColors.accentNavy,
                                        AppColors.primary,
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.face_retouching_natural_rounded,
                                      size: 72.sp,
                                      color: AppColors.liteSecondary.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                ),
                        ),

                        // Subtle Face Geometry Mesh Grid Overlay
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _FaceMeshGridPainter(
                              color: AppColors.white.withValues(alpha: 0.08),
                            ),
                          ),
                        ),

                        // Animated Center Verified Checkmark on Biometric Match
                        if (isSuccess)
                          Center(
                            child: AnimatedScale(
                              scale: isSuccess ? 1.0 : 0.4,
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutBack,
                              child: Container(
                                padding: EdgeInsets.all(18.r),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(
                                    alpha: 0.25,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.success,
                                    width: 3.w,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.success.withValues(
                                        alpha: 0.5,
                                      ),
                                      blurRadius: 24.r,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 42.sp,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            // 4. Live Floating Quality Guidance Pill
            Positioned(
              left: 20.w,
              right: 20.w,
              top: centerY + (ovalHeight / 2) + 14.h,
              child: Center(
                child: Obx(() {
                  final isSuccess = controller.isMatchSuccess.value;
                  final isPassed = controller.isAllChecksPassed.value;
                  final hasFace = controller.checkResult.value.faceCount > 0;

                  final Color pillColor;
                  final IconData pillIcon;

                  if (isSuccess) {
                    pillColor = AppColors.success;
                    pillIcon = Icons.check_circle_rounded;
                  } else if (isPassed) {
                    pillColor = AppColors.secondary;
                    pillIcon = Icons.verified_rounded;
                  } else if (hasFace) {
                    pillColor = AppColors.error;
                    pillIcon = Icons.warning_amber_rounded;
                  } else {
                    pillColor = AppColors.liteSecondary;
                    pillIcon = Icons.info_outline_rounded;
                  }

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: pillColor.withValues(alpha: 0.5),
                        width: 1.w,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 10.r,
                          offset: Offset(0, 3.h),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(pillIcon, size: 14.sp, color: pillColor),
                        AppSpaces.hSpace8,
                        Flexible(
                          child: Text(
                            controller.statusText.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.text12.copyWith(
                              color: pillColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Paints the dark surround mask with transparent elliptical cutout
class _OvalCutoutOverlayPainter extends CustomPainter {
  final Rect ovalRect;
  final Color overlayColor;

  _OvalCutoutOverlayPainter({
    required this.ovalRect,
    required this.overlayColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final holePath = Path()..addOval(ovalRect);

    final combinedPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      holePath,
    );

    final paint = Paint()..color = overlayColor;
    canvas.drawPath(combinedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _OvalCutoutOverlayPainter oldDelegate) {
    return oldDelegate.ovalRect != ovalRect ||
        oldDelegate.overlayColor != overlayColor;
  }
}

/// Subtle concentric elliptical mesh grid simulating biometric depth mapping
class _FaceMeshGridPainter extends CustomPainter {
  final Color color;

  const _FaceMeshGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);

    // Draw inner concentric face target ovals
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.75,
        height: size.height * 0.75,
      ),
      paint,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width * 0.5,
        height: size.height * 0.5,
      ),
      paint,
    );

    // Crosshairs
    canvas.drawLine(
      Offset(center.dx - 18, center.dy),
      Offset(center.dx + 18, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 18),
      Offset(center.dx, center.dy + 18),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceMeshGridPainter oldDelegate) => false;
}
