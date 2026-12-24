import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';

/// Soft tactile Claypresso card matching `--shadow-clay-card` & `--radius-lg`.
class ClayCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final bool showBorder;

  const ClayCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color = ClayTheme.surface,
    this.radius = 20,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: showBorder ? Border.all(color: ClayTheme.border, width: 1.2) : null,
        boxShadow: ClayTheme.clayCardShadow,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Decorative washi-tape strip echoing the website's handmade scrapbook aesthetic.
class WashiTape extends StatelessWidget {
  final Color color;
  final double width;
  final double angle;

  const WashiTape({
    super.key,
    this.color = ClayTheme.peach,
    this.width = 88,
    this.angle = -0.02,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: width,
        height: 20,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(3),
          border: const Border.symmetric(
            vertical: BorderSide(color: Colors.white54, width: 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: ClayTheme.espresso.withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded status pill using exact website functional palette.
class ClayPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const ClayPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  factory ClayPill.forOrderStatus(String status) {
    switch (status.toUpperCase()) {
      case 'SHIPPED':
      case 'DELIVERED':
      case 'COMPLETED':
      case 'PAID':
      case 'APPROVED':
      case 'ACTIVE':
        return ClayPill(
          label: status.replaceAll('_', ' '),
          bg: ClayTheme.successBg,
          fg: ClayTheme.success,
        );
      case 'CANCELLED':
      case 'REFUNDED':
      case 'REJECTED':
      case 'FAILED':
      case 'OUT_OF_STOCK':
        return ClayPill(
          label: status.replaceAll('_', ' '),
          bg: ClayTheme.dangerBg,
          fg: ClayTheme.danger,
        );
      case 'PROCESSING':
      case 'IN_PRODUCTION':
      case 'QUOTED':
        return ClayPill(
          label: status.replaceAll('_', ' '),
          bg: ClayTheme.infoBg,
          fg: ClayTheme.info,
        );
      default:
        return ClayPill(
          label: status.replaceAll('_', ' '),
          bg: ClayTheme.warningBg,
          fg: ClayTheme.warning,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: ClayTheme.body(
          10.5,
          weight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// Real product thumbnail loaded from the Claypresso Next.js server.
class ProductThumb extends StatelessWidget {
  final String? imagePath;
  final double size;
  final double radius;

  const ProductThumb({
    super.key,
    required this.imagePath,
    this.size = 54,
    this.radius = 12,
  });

  String? _resolveUrl() {
    final p = imagePath?.trim() ?? '';
    if (p.isEmpty) return null;
    if (p.startsWith('http://') || p.startsWith('https://')) return p;
    final prefix = p.startsWith('/') ? '' : '/';
    return '${ApiService.instance.baseUrl}$prefix$p';
  }

  @override
  Widget build(BuildContext context) {
    final url = _resolveUrl();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ClayTheme.cream,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: ClayTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? const Icon(Icons.auto_awesome, color: ClayTheme.warmBrown, size: 22)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.inventory_2_outlined,
                color: ClayTheme.warmBrown,
                size: 22,
              ),
            ),
    );
  }
}
