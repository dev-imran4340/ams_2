import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/utils/app_spaces.dart';
import '../../../core/widgets/custom_screen_header.dart';
import '../../../core/widgets/custom_state_view.dart';
import '../../../core/widgets/employee_ambient_header.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../controller/notification_controller.dart';
import 'components/notification_filter_chip.dart';
import 'components/notification_tile.dart';

/// In-App Notifications Screen (The Bell)
/// Displays paginated notifications, filter by unread, and navigates seamlessly.
class NotificationsView extends GetView<NotificationController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return NetworkBoundaryWrapper(
      onRetry: () => controller.loadNotifications(isRefresh: true),
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: Stack(
          children: [
            // 1. Curved Ambient Gradient Header
            EmployeeAmbientHeader(height: 220.h),

            // 2. Sticky Header + Filter Bar + Scrollable Body
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
                    child: Obx(() {
                      final unread = controller.unreadCount.value;
                      final isMarking = controller.isMarkingAllRead.value;
                      final hasUnread = unread > 0;
                      final isNavigating =
                          controller.isNavigatingToPreferences.value;

                      return CustomScreenHeader(
                        title: 'Notifications',
                        subtitle:
                            'Filter and manage your alerts • $unread unread',
                        onBack: () => Get.back(),
                        actions: [
                          if (isMarking)
                            Padding(
                              padding: EdgeInsets.all(9.r),
                              child: SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.w,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else
                            CustomScreenHeader.actionButton(
                              icon: Icons.done_all_rounded,
                              tooltip: 'Mark all as read',
                              iconColor: hasUnread
                                  ? AppColors.secondary
                                  : AppColors.subTextColor,
                              onTap: !hasUnread
                                  ? () {}
                                  : controller.markAllAsRead,
                            ),
                          AppSpaces.hSpace8,
                          if (isNavigating)
                            Padding(
                              padding: EdgeInsets.all(9.r),
                              child: SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.w,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          else
                            CustomScreenHeader.actionButton(
                              icon: Icons.settings_outlined,
                              tooltip: 'Notification Settings',
                              onTap: controller.navigateToPreferences,
                            ),
                        ],
                      );
                    }),
                  ),

                  AppSpaces.vSpace12,

                  // 1. Filter Chips (All vs Unread)
                  _buildFilterSection(),

                  // 2. Main Notifications List with Pull-to-Refresh
                  Expanded(
                    child: Obx(() {
                      if (controller.isLoading.value &&
                          controller.notifications.isEmpty) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: AppColors.secondary,
                            strokeWidth: 2.5.w,
                          ),
                        );
                      }

                      if (controller.notifications.isEmpty) {
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            return RefreshIndicator(
                              onRefresh: () =>
                                  controller.loadNotifications(isRefresh: true),
                              color: AppColors.secondary,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14.w,
                                      ),
                                      child: CustomStateView.empty(
                                        title:
                                            controller.selectedFilter.value ==
                                                    'unread'
                                                ? 'All Caught Up!'
                                                : 'No Notifications Yet',
                                        message: controller
                                                    .selectedFilter.value ==
                                                'unread'
                                            ? 'You have reviewed all incoming requests and alerts.'
                                            : 'When you receive request approvals, reminders, or team alerts, they will appear here.',
                                        buttonText: 'Refresh',
                                        onAction: () =>
                                            controller.loadNotifications(
                                              isRefresh: true,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () =>
                            controller.loadNotifications(isRefresh: true),
                        color: AppColors.secondary,
                        child: ListView.builder(
                          controller: controller.scrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 10.h,
                          ),
                          itemCount: controller.notifications.length +
                              (controller.isLoadingMore.value ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == controller.notifications.length) {
                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.h),
                                child: Center(
                                  child: SizedBox(
                                    width: 24.w,
                                    height: 24.w,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.w,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final item = controller.notifications[index];
                            return NotificationTile(
                              item: item,
                              onTap: () => controller.onNotificationTap(item),
                            );
                          },
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
      child: Obx(() {
        final current = controller.selectedFilter.value;
        final unread = controller.unreadCount.value;

        return Row(
          children: [
            NotificationFilterChip(
              label: 'All Notifications',
              isSelected: current == 'all',
              onTap: () => controller.changeFilter('all'),
            ),
            AppSpaces.hSpace8,
            NotificationFilterChip(
              label: 'Unread Only',
              count: unread,
              isSelected: current == 'unread',
              onTap: () => controller.changeFilter('unread'),
            ),
          ],
        );
      }),
    );
  }
}
