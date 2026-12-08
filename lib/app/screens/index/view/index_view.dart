import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_colors.dart';
import '../../../core/widgets/network_boundary_wrapper.dart';
import '../controller/index_controller.dart';
import '../../main_shell/view/components/app_drawer.dart';
import 'components/exit_app_dialog.dart';
import 'components/floating_bottom_nav_bar.dart';

class IndexView extends StatefulWidget {
  const IndexView({super.key});

  @override
  State<IndexView> createState() => _IndexViewState();
}

class _IndexViewState extends State<IndexView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final IndexController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<IndexController>()
        ? Get.find<IndexController>()
        : Get.put(IndexController(repo: Get.find()));
    controller.registerScaffoldKey(_scaffoldKey);
  }

  @override
  void dispose() {
    controller.unregisterScaffoldKey(_scaffoldKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: NetworkBoundaryWrapper(
        onRetry: () async {
          await controller.fetchMe();
        },
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            if (controller.currentIndex.value != 0) {
              controller.changeTab(0);
              return;
            }
            final shouldExit = await ExitAppDialog.show();
            if (shouldExit) {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            key: _scaffoldKey,
            endDrawer: const AppDrawer(),
            backgroundColor: AppColors.backgroundColor,
            extendBody: true,
            body: Stack(
              children: [
                // 1. IndexedStack preserves state & scroll position across all dynamic tabs
                Obx(() {
                  final tabs = controller.navTabs;
                  if (tabs.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final safeIndex = controller.currentIndex.value.clamp(
                    0,
                    tabs.length - 1,
                  );

                  final loaded = controller.loadedTabIndexes;

                  return IndexedStack(
                    index: safeIndex,
                    children: List.generate(tabs.length, (i) {
                      if (loaded.contains(i)) {
                        return tabs[i].buildWidget();
                      } else {
                        return const SizedBox.shrink();
                      }
                    }),
                  );
                }),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: const FloatingBottomNavBar(),
                ),

                // 2. Floating Executive Bottom Navigation Bar
              ],
            ),
            // bottomNavigationBar: ,
          ),
        ),
      ),
    );
  }
}
