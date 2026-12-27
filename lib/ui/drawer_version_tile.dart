import 'package:material_ui/material_ui.dart';
import 'package:news_glance/l10n/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DrawerVersionTile extends StatefulWidget {
  const DrawerVersionTile({super.key});

  @override
  State<DrawerVersionTile> createState() => _DrawerVersionTileState();
}

class _DrawerVersionTileState extends State<DrawerVersionTile> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  @override
  Widget build(BuildContext context) {
    if (_version.isEmpty) {
      return const SizedBox.shrink();
    } else {
      final AppLocalizations? l10n = AppLocalizations.of(context);
      final TextStyle? style = Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Center(
          child: Text(
            l10n?.version(_version) ?? 'Version $_version',
            style: style,
          ),
        ),
      );
    }
  }

  Future<void> _loadVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = packageInfo.version;
      });
    }
  }
}
