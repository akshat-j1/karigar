import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class DemoResetLogo extends StatelessWidget {
  const DemoResetLogo({super.key, required this.child, this.onReset});

  final Widget child;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    if (onReset == null) return child;
    return GestureDetector(
      onLongPress: () async {
        final l10n = AppLocalizations.of(context)!;
        final reset = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.demoResetTitle),
            content: Text(l10n.demoResetDescription),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancelButton),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.demoResetTitle),
              ),
            ],
          ),
        );
        if (context.mounted && reset == true) onReset!();
      },
      child: child,
    );
  }
}
