import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

class AppToast {
  AppToast._();

  static OverlayEntry? _activeEntry;

  static void _dismissActive() {
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static void showSuccess(
    BuildContext context, {
    required String title,
    String? subtitle,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    _showCentered(
      context,
      isSuccess: true,
      title: title,
      subtitle: subtitle,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void showError(
    BuildContext context, {
    String? message,
    String? title,
    String? subtitle,
    Duration duration = const Duration(milliseconds: 2600),
  }) {
    _showCentered(
      context,
      isSuccess: false,
      title: title ?? 'Terjadi Kesalahan',
      subtitle: subtitle ?? message,
      duration: duration,
    );
  }

  static void _showCentered(
    BuildContext context, {
    required bool isSuccess,
    required String title,
    String? subtitle,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isSuccess ? const Color(0xFF178401) : const Color(0xFFCC0000),
          content: Text(subtitle != null ? '$title: $subtitle' : title),
          duration: duration,
        ),
      );
      return;
    }

    _dismissActive();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CenteredMyTimoPopup(
        isSuccess: isSuccess,
        title: title,
        subtitle: subtitle,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        onDismissed: () {
          if (_activeEntry == entry) {
            _dismissActive();
          } else {
            entry.remove();
          }
        },
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _CenteredMyTimoPopup extends StatefulWidget {
  final bool isSuccess;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDismissed;

  const _CenteredMyTimoPopup({
    required this.isSuccess,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_CenteredMyTimoPopup> createState() => _CenteredMyTimoPopupState();
}

class _CenteredMyTimoPopupState extends State<_CenteredMyTimoPopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  Timer? _dismissTimer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _controller.forward();
    _dismissTimer = Timer(widget.duration, _closeNow);
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _closeNow() {
    if (_dismissed) return;
    _dismissed = true;
    _dismissTimer?.cancel();
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor =
        widget.isSuccess ? const Color(0xFF178401) : const Color(0xFFCC0000);
    final iconGradient = widget.isSuccess
        ? const [Color(0xFFE7FDDD), Color(0xFFC5F3C1)]
        : const [Color(0xFFFEE2E2), Color(0xFFFECACA)];
    final iconShadowColor = widget.isSuccess
        ? const Color(0xFF178401).withValues(alpha: 0.16)
        : const Color(0xFFCC0000).withValues(alpha: 0.16);

    return IgnorePointer(
      ignoring: widget.actionLabel == null,
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: FadeTransition(
              opacity: _opacity,
              child: ScaleTransition(
                scale: _scale,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 334),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 22,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: iconGradient,
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: iconShadowColor,
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.isSuccess
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: accentColor,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: Color(0xFF111827),
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.subtitle!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              color: Color(0xFF4B5563),
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ],
                        if (widget.actionLabel != null &&
                            widget.onAction != null) ...[
                          const SizedBox(height: 14),
                          TextButton(
                            onPressed: () {
                              _closeNow();
                              widget.onAction?.call();
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFFEAF9E7),
                              foregroundColor: accentColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: Text(
                              widget.actionLabel!,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormValidationBanner extends StatelessWidget {
  final String title;
  final String message;

  const FormValidationBanner({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F0),
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.tomatoRed,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.tomatoRedDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFFC62828),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
