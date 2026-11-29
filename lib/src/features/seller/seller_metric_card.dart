import 'package:material_ui/material_ui.dart';

import '../../core/theme/design.dart';

class SellerMetricCard extends StatelessWidget {
  const SellerMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
<<<<<<< HEAD
=======
    this.foregroundColor = ink,
>>>>>>> origin/main
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
<<<<<<< HEAD
=======
  final Color foregroundColor;
>>>>>>> origin/main
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
<<<<<<< HEAD
    borderRadius: BorderRadius.circular(AppRadii.metric),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.metric),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: ink),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: const TextStyle(color: ink)),
=======
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 13, 15),
        child: Row(
          children: [
            Icon(icon, color: foregroundColor, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foregroundColor.withValues(alpha: 0.92),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foregroundColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.trending_up_rounded,
              color: foregroundColor.withValues(alpha: 0.9),
              size: 18,
            ),
>>>>>>> origin/main
          ],
        ),
      ),
    ),
  );
}
