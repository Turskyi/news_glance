import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:news_glance/l10n/app_localizations.dart';

class PinWidgetSection extends StatelessWidget {
  const PinWidgetSection({required this.l10n, super.key});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            l10n.pinWidget,
            style: TextStyle(
              fontSize: textTheme.titleLarge?.fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(l10n.pinWidgetDescription, style: textTheme.bodySmall),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _onPinWidgetPressed,
              icon: const Icon(Icons.push_pin_outlined),
              label: Text(l10n.pinWidget),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onPinWidgetPressed() {
    return HomeWidget.requestPinWidget(
      qualifiedAndroidName: 'com.turskyi.news_glance.NewsWidget',
    );
  }
}
