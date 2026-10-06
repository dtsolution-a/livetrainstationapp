import '../services/station_lookup_service.dart';
import 'package:easy_localization/easy_localization.dart';
import '../utils/l10n.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/live_tracking_provider.dart';
import '../theme/app_theme.dart';

class SearchHistoryListScreen extends StatelessWidget {
  final bool isLive;
  
  const SearchHistoryListScreen({super.key, required this.isLive});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('search_history'.tr()),
      ),
      body: Consumer<LiveTrackingProvider>(
        builder: (ctx, provider, child) {
          if (provider.trainHistory.isEmpty) {
            return Center(child: Text('no_recent_searches'.tr()));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: provider.trainHistory.length,
            separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
            itemBuilder: (ctx, idx) {
              final raw = provider.trainHistory[idx];
              final parts = raw.split('|');
              final tNo = parts.isNotEmpty ? parts[0] : raw;
              final tName = StationLookupService.instance.trainName(tNo, parts.length > 1 ? parts[1] : 'unknown_train'.tr(), context.locale.languageCode);
              final tDate = parts.length > 2 ? parts[2] : '';
              
              String formattedDate = tDate;
              try {
                if (tDate.contains('-')) {
                    final dt = DateTime.parse(tDate);
                    formattedDate = L10n.dayMonth(dt);
                }
              } catch (_) {}

              return InkWell(
                onTap: () {
                  Navigator.pop(context, tNo);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(tNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(tName, style: const TextStyle(fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (formattedDate.isNotEmpty && formattedDate != 'N/A')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(formattedDate, style: TextStyle(fontSize: 12, color: AppTheme.mutedColor(context))),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
