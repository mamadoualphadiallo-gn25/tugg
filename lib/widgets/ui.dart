import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF172541);
  static const navySoft = Color(0xFF273958);
  static const rose = Color(0xFFD94F91);
  static const roseLight = Color(0xFFFFEAF4);
  static const green = Color(0xFF1D9A78);
  static const amber = Color(0xFFE5A43B);
  static const blue = Color(0xFF4A78C2);
  static const canvas = Color(0xFFF5F7FB);
  static const line = Color(0xFFE8ECF3);
  static const muted = Color(0xFF78849A);
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, required this.subtitle, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 5),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
              ]),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.icon, required this.color, this.note});

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? note;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: AppColors.line),
          boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x080D1B35), blurRadius: 22, offset: Offset(0, 8))],
        ),
        child: Row(children: <Widget>[
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text(value, style: const TextStyle(color: AppColors.navy, fontSize: 23, fontWeight: FontWeight.w800)),
              if (note != null) Text(note!, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          ),
        ]),
      );

  static Color colorWithOpacity(Color color, double opacity) => color.withValues(alpha: opacity);
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x060D1B35), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: child,
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message, this.icon = Icons.inbox_outlined});

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Icon(icon, color: AppColors.rose, size: 44),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ]),
        ),
      );
}
