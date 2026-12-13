import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/notification_item_model.dart';
import '../providers/notification_provider.dart';
import '../services/notification_service.dart';

class NotificationCenterSheet {
  NotificationCenterSheet._();

  static void show(BuildContext context) {
    try {
      context.read<NotificationProvider>().loadFromDatabase();
    } catch (_) {}

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Consumer<NotificationProvider>(
                builder: (ctx, notifProvider, _) {
                  final items = notifProvider.items;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pusat Notifikasi',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                          if (items.any((e) => !e.isRead))
                            TextButton(
                              onPressed: () => notifProvider.markAllAsRead(),
                              child: const Text(
                                'Tandai Dibaca',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF178401),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Text(
                        'Ketuk notifikasi untuk langsung menuju halaman terkait',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (items.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 28,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F5F0),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 36,
                                color: Color(0xFF9CA3AF),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada notifikasi tersimpan',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4B5563),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pengingat scan, hasil diagnosis, jadwal penanganan, dan monitoring akan tampil di sini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, index) {
                              final item = items[index];
                              return _buildItemTile(
                                sheetCtx,
                                item,
                                onDelete: () =>
                                    notifProvider.deleteNotification(item.id),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _buildItemTile(
    BuildContext sheetCtx,
    AppNotificationItem item, {
    required VoidCallback onDelete,
  }) {
    final style = _styleForModule(item.module);
    return Material(
      color: item.isRead ? const Color(0xFFF9FAFB) : const Color(0xFFF3FAF1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.pop(sheetCtx);
          NotificationService.instance.handleNotificationTap(item.payload);
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: item.isRead
                  ? const Color(0xFFE5E7EB)
                  : const Color(0xFFC5F3C1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: style.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: style.bg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            style.label,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: style.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (!item.isRead)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF178401),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF9CA3AF),
                ),
                tooltip: 'Hapus notifikasi',
              ),
            ],
          ),
        ),
      ),
    );
  }

  static ({IconData icon, Color color, Color bg, String label}) _styleForModule(
    String module,
  ) {
    switch (module) {
      case 'modul_1':
        return (
          icon: Icons.camera_alt_outlined,
          color: const Color(0xFFDF4B2C),
          bg: const Color(0xFFFEE2E2),
          label: 'Pemindaian',
        );
      case 'modul_2':
        return (
          icon: Icons.biotech_outlined,
          color: const Color(0xFF178401),
          bg: const Color(0xFFEAF9E7),
          label: 'Diagnosis AI',
        );
      case 'modul_3':
        return (
          icon: Icons.medical_services_outlined,
          color: const Color(0xFFBA6900),
          bg: const Color(0xFFFEF3C7),
          label: 'Penanganan',
        );
      case 'modul_4':
      default:
        return (
          icon: Icons.monitor_heart_outlined,
          color: const Color(0xFF0369A1),
          bg: const Color(0xFFE0F2FE),
          label: 'Monitoring',
        );
    }
  }
}
