import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:news_glance/application_services/home_widget_service_impl.dart';
import 'package:news_glance/application_services/repositories/news_repository_impl.dart';
import 'package:news_glance/domain_models/actionable_insight.dart';
import 'package:news_glance/domain_models/app_locale.dart';
import 'package:news_glance/domain_models/conclusion_ui_style.dart';
import 'package:news_glance/domain_models/news_article.dart';
import 'package:news_glance/domain_services/home_widget_service.dart';
import 'package:news_glance/domain_services/use_cases/compute_news_checksum.dart';
import 'package:news_glance/infrastructure/persistence/shared_preferences_briefing_persistence.dart';
import 'package:news_glance/infrastructure/web_services/rest/client/rest_client.dart';
import 'package:news_glance/res/constants.dart' as constants;
import 'package:news_glance/res/storage_keys.dart' as storage_keys;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

bool get supportsBackgroundWidgetUpdates {
  return !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);
}

Future<void> setupBackgroundWidgetUpdates([int? frequencyMinutes]) async {
  if (supportsBackgroundWidgetUpdates) {
    try {
      await Workmanager().initialize(callbackDispatcher);
      int frequency =
          frequencyMinutes ??
          await const HomeWidgetServiceImpl().getWidgetUpdateFrequency();
      if (frequency < constants.minWidgetUpdateFrequencyMinutes) {
        frequency = constants.minWidgetUpdateFrequencyMinutes;
      }

      try {
        await Workmanager().registerPeriodicTask(
          constants.backgroundUniqueName,
          constants.backgroundTaskName,
          frequency: Duration(minutes: frequency),
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        );
      } catch (e) {
        debugPrint(
          'Background widget update failed in '
          'Workmanager.registerPeriodicTask: $e',
        );
      }
    } catch (e) {
      debugPrint(
        'Background widget update failed in Workmanager.initialize: $e',
      );
    }
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  try {
    Workmanager().executeTask((String _, Map<String, Object?>? _) async {
      return performWidgetUpdateTick();
    });
  } catch (e) {
    debugPrint('Error while WorkManager.executeTask: $e');
  }
}

Future<bool> performWidgetUpdateTick() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String languageCode =
        prefs.getString(storage_keys.locale) ?? AppLocale.english.languageCode;
    final int styleIndex = prefs.getInt(storage_keys.conclusionUiStyle) ?? 0;

    final ConclusionUiStyle style =
        (styleIndex >= 0 && styleIndex < ConclusionUiStyle.values.length)
        ? ConclusionUiStyle.values[styleIndex]
        : ConclusionUiStyle.insight;

    final String countryCode =
        languageCode.startsWith(AppLocale.ukrainian.languageCode)
        ? 'ua'
        : constants.internationalCode;

    final Dio dio = Dio();
    final RestClient restClient = RestClient(dio, baseUrl: constants.baseUrl);
    final NewsRepositoryImpl newsRepository = NewsRepositoryImpl(restClient);
    final SharedPreferencesBriefingPersistence briefingPersistence =
        SharedPreferencesBriefingPersistence();
    final ComputeNewsChecksum computeChecksum = ComputeNewsChecksum();
    const HomeWidgetService homeWidgetService = HomeWidgetServiceImpl();

    final List<NewsArticle> news = await newsRepository.getNews(
      countryCode: countryCode,
    );

    if (news.isEmpty) {
      return false;
    } else {
      final int checksum = computeChecksum(news);
      ActionableInsight? insight;

      if (style.isConclusion) {
        insight = await briefingPersistence.getConclusion(checksum);
        if (insight == null) {
          insight = await newsRepository.getNewsConclusion(
            news,
            lang: languageCode,
          );
          await briefingPersistence.saveConclusion(
            checksum: checksum,
            insight: insight,
          );
        }
      } else if (style.isSummary) {
        insight = await briefingPersistence.getSummary(checksum);
        if (insight == null) {
          insight = await newsRepository.getNewsSummary(
            news,
            lang: languageCode,
          );
          await briefingPersistence.saveSummary(
            checksum: checksum,
            insight: insight,
          );
        }
      } else {
        insight = await briefingPersistence.getInsight(checksum);
        if (insight == null) {
          insight = await newsRepository.getActionableInsight(
            news,
            lang: languageCode,
          );
          await briefingPersistence.saveInsight(
            checksum: checksum,
            insight: insight,
          );
        }
      }

      await briefingPersistence.saveLastFetchTime(DateTime.now());

      if (style.isConclusion) {
        final String? title = insight.conclusion.split('\n').firstOrNull;
        await homeWidgetService.updateHomeWidget(
          headlineTitle: title ?? '',
          headlineDescription: insight.conclusion,
        );
      } else {
        await homeWidgetService.updateHomeWidgetWithSignal(insight: insight);
      }

      return true;
    }
  } catch (e) {
    debugPrint('Background widget update failed: $e');
    return false;
  }
}
