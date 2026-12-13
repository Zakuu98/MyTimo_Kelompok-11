import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';

class MonitoringHeader extends StatelessWidget {
  final String title;
  final bool hasUnreadNotification;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onBackTap;

  const MonitoringHeader({
    super.key,
    this.title = 'Monitoring Tanaman',
    this.hasUnreadNotification = true,
    this.onNotificationTap,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: MonitoringConstants.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(MonitoringConstants.headerRadius),
          bottomRight: Radius.circular(MonitoringConstants.headerRadius),
        ),
        boxShadow: MonitoringConstants.headerShadow,
      ),
      padding: EdgeInsets.only(
        top: topPadding + AppSizes.p14,
        bottom: AppSizes.p20,
        left: AppSizes.p20,
        right: AppSizes.p20,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: onBackTap ??
                () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    try {
                      Provider.of<NavigationProvider>(context, listen: false)
                          .goBackTab();
                    } catch (_) {}
                  }
                },
            child: Container(
              width: 36,
              height: 36,
              color: Colors.transparent,
              alignment: Alignment.centerLeft,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.textWhite,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 8),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                height: 24.0 / 16.0,
                color: AppColors.textWhite,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          InkWell(
            onTap: onNotificationTap ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Membuka Pusat Notifikasi (Tab Monitoring)...',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
            borderRadius: BorderRadius.circular(MonitoringConstants.bellSize / 2),
            child: Container(
              width: MonitoringConstants.bellSize,
              height: MonitoringConstants.bellSize,
              decoration: BoxDecoration(
                color: MonitoringConstants.bellBackground,
                shape: BoxShape.circle,
                border: Border.all(
                  color: MonitoringConstants.bellBorder,
                  width: 1.0,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: MonitoringConstants.bellIconSize,
                    color: AppColors.textWhite,
                  ),

                  if (hasUnreadNotification)
                    Positioned(
                      top: 6.0,
                      right: 6.0,
                      child: Container(
                        width: MonitoringConstants.unreadBadgeSize,
                        height: MonitoringConstants.unreadBadgeSize,
                        decoration: BoxDecoration(
                          color: MonitoringConstants.unreadBadgeRed,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.textWhite,
                            width: MonitoringConstants.unreadBadgeBorder,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
