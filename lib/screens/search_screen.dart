import 'station_board_screen.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/station_lookup_service.dart';
import '../providers/search_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_swap_card.dart';
import 'search_results_screen.dart';
import 'live_screen.dart';

class SearchScreen extends StatefulWidget {
  final String? initialQuery; 
  final void Function(int, {String? mode, String? query})? onNavigate;

  const SearchScreen({super.key, this.initialQuery, this.onNavigate});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // Search Trains
  String _from = '';
  String _to = '';
  DateTime? _voiceDate; // set when the route was spoken; consumed by the next search

  @override
  void initState() {
    super.initState();

    final query = widget.initialQuery;
    if (query != null && query.contains('|')) {
      final parts = query.split('|');
      _from = parts[0];
      _to = parts.length > 1 ? parts[1] : '';
      if (parts.length > 2) _voiceDate = DateTime.tryParse(parts[2]);
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(context));
    }
  }

  Future<void> _search(BuildContext context) async {
    if (_from.isEmpty || _to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('enter_source_dest'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    final from = _from.toUpperCase();
    final to = _to.toUpperCase();
    final date = _voiceDate;
    _voiceDate = null;
    final results = await context.read<SearchProvider>().searchTrains(from, to);
    if (results != null && context.mounted) {
      // Replace the search form so Back from the results returns to Home.
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => SearchResultsScreen(from: from, to: to, trains: results, initialDate: date)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('search_trains_title'.tr()),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StationSwapCard(
              initialFrom: _from,
              initialTo: _to,
              onSearch: (from, to) {
                _from = from;
                _to = to;
                _search(context);
              },
              onVoiceRoute: (from, to, date) {
                _from = from;
                _to = to;
                _voiceDate = date;
                _search(context);
              },
            ),
            const SizedBox(height: 24),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              margin: const EdgeInsets.only(bottom: 12),
              onTap: () {
                widget.onNavigate?.call(2, mode: 'train');
              },
              child: Row(
                children: [
                  Icon(Icons.train_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Expanded(child: Text('train_no_name'.tr(), style: theme.textTheme.titleMedium)),
                  Icon(Icons.chevron_right_rounded, color: AppTheme.mutedColor(context)),
                ],
              ),
            ),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              margin: const EdgeInsets.only(bottom: 24),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StationBoardScreen())),
              child: Row(
                children: [
                  Icon(Icons.departure_board_rounded, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Expanded(child: Text('station_board'.tr(), style: theme.textTheme.titleMedium)),
                  Icon(Icons.chevron_right_rounded, color: AppTheme.mutedColor(context)),
                ],
              ),
            ),
            const AdPlaceholder(type: AdType.banner, height: 60),
            const SizedBox(height: 16),
            _buildRecentSearches(context),
            const SizedBox(height: 16),
            Consumer<SearchProvider>(
              builder: (ctx, provider, child) {
                if (provider.error != null) {
                  final msg = provider.error!;
                  final isOffline = msg.toLowerCase().contains('internet') ||
                      msg.toLowerCase().contains('wi-fi') ||
                      msg.contains('इंटरनेट');
                  return Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.statusCancelled.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isOffline ? Icons.wifi_off_rounded : Icons.info_outline_rounded,
                          color: AppTheme.statusCancelled,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            msg,
                            style: const TextStyle(
                              color: AppTheme.statusCancelled,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearches(BuildContext context) {
    return Consumer<SearchProvider>(
      builder: (ctx, provider, child) {
        if (provider.routeHistory.isEmpty) return const SizedBox();
        final displayList = provider.routeHistory.take(10).toList();
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('recent_searches'.tr(), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayList.length,
              separatorBuilder: (ctx, idx) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) {
                final raw = displayList[idx];
                final parts = raw.split('|');
                if (parts.length < 2) return const SizedBox();
                final fromCode = parts[0];
                final toCode = parts[1];

                return InkWell(
                  onTap: () {
                    setState(() {
                      _from = fromCode;
                      _to = toCode;
                    });
                    _search(context);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.history_rounded, color: Theme.of(context).colorScheme.tertiary, size: 20),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Row(
                            children: [
                              Text(fromCode, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8.0),
                                child: Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.grey),
                              ),
                              Text(toCode, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
