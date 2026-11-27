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
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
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
          ],
        ),
      ),
    ),
  );
}
