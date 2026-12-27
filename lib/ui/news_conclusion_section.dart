import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:news_glance/application_services/blocs/news_bloc.dart';
import 'package:news_glance/domain_models/actionable_insight.dart';
import 'package:news_glance/domain_models/app_locale.dart';
import 'package:news_glance/domain_models/conclusion_ui_style.dart';
import 'package:news_glance/l10n/app_localizations.dart';
import 'package:news_glance/ui/markdown_preview.dart';
import 'package:news_glance/ui/save_briefing_button.dart';

class NewsConclusionSection extends StatelessWidget {
  const NewsConclusionSection({
    required this.insight,
    this.textColor,
    this.searchQuery,
    super.key,
  });

  final ActionableInsight insight;
  final Color? textColor;
  final String? searchQuery;

  @override
  Widget build(BuildContext context) {
    final String conclusion = insight.conclusion;
    final Color effectiveColor =
        textColor ?? Theme.of(context).colorScheme.onSurface;
    final AppLocalizations? l10n = AppLocalizations.of(context);

    if (l10n == null) {
      return const SizedBox.shrink();
    } else {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: conclusion.trim().isNotEmpty
            ? LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final String plainText = MarkdownPreview.getPlainText(
                    conclusion,
                  );
                  final TextPainter textPainter = TextPainter(
                    text: TextSpan(
                      text: plainText,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: effectiveColor),
                    ),
                    maxLines: 10,
                    textDirection: TextDirection.ltr,
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(maxWidth: constraints.maxWidth);

                  final bool hasOverflow = textPainter.didExceedMaxLines;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MarkdownPreview(
                        text: conclusion.trim(),
                        color: effectiveColor,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                if (hasOverflow)
                                  ElevatedButton(
                                    onPressed: () => _showFullConclusionDialog(
                                      context,
                                      conclusion,
                                    ),
                                    child: Text(l10n.readMore),
                                  ),
                                ElevatedButton(
                                  onPressed: () => _speak(context, conclusion),
                                  child: Text(l10n.readAloud),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                SaveBriefingButton(
                                  insight: insight,
                                  type: ConclusionUiStyle.conclusion,
                                  searchQuery: searchQuery,
                                  color: effectiveColor,
                                ),
                                Tooltip(
                                  message: l10n.shareBriefing,
                                  child: constraints.maxWidth > 360
                                      ? ElevatedButton.icon(
                                          onPressed: () {
                                            context.read<NewsBloc>().add(
                                              ShareBriefingEvent(conclusion),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.share,
                                            size: 18,
                                          ),
                                          label: Text(l10n.shareBriefing),
                                        )
                                      : ElevatedButton(
                                          onPressed: () {
                                            context.read<NewsBloc>().add(
                                              ShareBriefingEvent(conclusion),
                                            );
                                          },
                                          child: const Icon(
                                            Icons.share,
                                            size: 18,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (insight.model != null &&
                          insight.model!.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Analyzed by ${insight.model}',
                            style: TextStyle(
                              fontSize: 10,
                              color: effectiveColor.withValues(alpha: 0.4),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              )
            : const SizedBox(),
      );
    }
  }

  Future<void> _speak(BuildContext context, String text) async {
    final String languageCode = Localizations.localeOf(context).languageCode;
    final FlutterTts flutterTts = FlutterTts();
    if (!kIsWeb) {
      if (Platform.isIOS) {
        await flutterTts.setSharedInstance(true);
        await flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          <IosTextToSpeechAudioCategoryOptions>[
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          ],
          IosTextToSpeechAudioMode.voicePrompt,
        );
      } else {
        // No special configuration needed for other platforms.
      }
    } else {
      // Web uses browser's native TTS configuration.
    }

    final String ttsLanguage = AppLocale.fromLanguageCode(
      languageCode,
    ).ttsLanguage;

    await flutterTts.setLanguage(ttsLanguage);
    await flutterTts.setPitch(1.0);
    await flutterTts.speak(text);
  }

  void _showFullConclusionDialog(BuildContext context, String conclusion) {
    final AppLocalizations? l10n = AppLocalizations.of(context);
    if (l10n == null) {
      return;
    } else {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.conclusion,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    child: MarkdownBody(
                      selectable: true,
                      data: conclusion.trim(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: Navigator.of(context).pop,
                    child: Text(l10n.cancel),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }
}
