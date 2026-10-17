import '../services/station_lookup_service.dart';
import 'package:easy_localization/easy_localization.dart';
import '../utils/l10n.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/alarm_provider.dart';
import '../providers/live_tracking_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/active_alarm_card.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/train_field.dart';
import '../widgets/premium_card.dart';
import '../widgets/premium_button.dart';
import 'live_train_result_screen.dart';
import 'train_info_result_screen.dart';
import 'search_history_list_screen.dart';

class LiveScreen extends StatefulWidget {
  final String? initialMode; 
  final String? initialQuery;
  final String? boardStationCode;
  final String? destStationCode;
  final DateTime? initialDate;

  const LiveScreen({
    super.key, 
    this.initialMode, 
    this.initialQuery,
    this.boardStationCode,
    this.destStationCode,
    this.initialDate,
  });

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  String _trainNo = '';
  DateTime? _selectedDate;

  String get _formattedDate {
    if (_selectedDate == null) return 'auto_live_running'.tr();
    return '${_selectedDate!.day.toString().padLeft(2, '0')}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.year}';
  }
  
  String get _apiDate {
    if (_selectedDate == null) return '';
    return '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    final query = widget.initialQuery;
    if (query != null && query.isNotEmpty) {
      _trainNo = query;
      if (RegExp(r'^\d{5}$').hasMatch(query)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _trackTrain(context, replace: true));
      }
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 4)),
      lastDate: DateTime.now().add(const Duration(days: 4)),
    );
    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  Future<void> _trackTrain(BuildContext context, {bool replace = false}) async {
    if (_trainNo.length != 5) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('enter_valid_train_no'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    
    final provider = context.read<LiveTrackingProvider>();
    final data = await provider.trackTrain(_trainNo, _apiDate);
    
    if (data != null && context.mounted) {
      final route = MaterialPageRoute(builder: (_) => LiveTrainResultScreen(
        initialData: data,
        trainNumber: _trainNo,
        date: data.date.isNotEmpty ? data.date : _apiDate,
        boardStationCode: widget.boardStationCode,
        destStationCode: widget.destStationCode,
        initialIsGpsEstimate: provider.isGpsEstimate,
      ));
      if (replace) {
        Navigator.of(context).pushReplacement(route);
      } else {
        Navigator.of(context).push(route);
      }
    } else if (context.mounted) {
      final info = await provider.getTrainInfo(_trainNo);
      if (info != null && context.mounted) {
        provider.clearLive(); 
        final route = MaterialPageRoute(builder: (_) => TrainInfoResultScreen(data: info));
        if (replace) {
          Navigator.of(context).pushReplacement(route);
        } else {
          Navigator.of(context).push(route);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('live_status'.tr()),
        centerTitle: false,
      ),
      body: _buildLiveTrainTab(),
    );
  }

  Widget _buildLiveTrainTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Consumer<AlarmProvider>(
            builder: (context, alarm, _) {
              if (!alarm.isActive) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ActiveAlarmCard(
                  alarm: alarm,
                  onTap: () => setState(() => _trainNo = alarm.trainNo ?? _trainNo),
                ),
              );
            },
          ),
          PremiumCard(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                TrainField(
                  key: ValueKey('trainField-'),
                  label: 'train_number_or_name'.tr(),
                  initialValue: _trainNo,
                  onChanged: (v) => _trainNo = v,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderColor(context)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month_rounded, color: AppTheme.mutedColor(context)),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('journey_date'.tr(), style: TextStyle(fontSize: 12, color: AppTheme.mutedColor(context))),
                            const SizedBox(height: 4),
                            Text(_formattedDate, style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurface, fontWeight: _selectedDate == null ? FontWeight.bold : FontWeight.normal)),
                          ],
                        ),
                        const Spacer(),
                        if (_selectedDate != null)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () => setState(() => _selectedDate = null),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        if (_selectedDate != null) const SizedBox(width: 8),
                        Icon(Icons.edit_calendar_rounded, color: Theme.of(context).colorScheme.primary, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Consumer<LiveTrackingProvider>(
                  builder: (ctx, provider, child) => SizedBox(
                    width: double.infinity,
                    child: PremiumButton(
                      text: 'track_train'.tr(),
                      icon: Icons.radar_rounded,
                      isLoading: provider.isLoading,
                      onPressed: () => _trackTrain(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const AdPlaceholder(type: AdType.banner, height: 60),
          const SizedBox(height: 24),
          _buildRecentSearches(context),
          const SizedBox(height: 16),
          Consumer<LiveTrackingProvider>(
            builder: (ctx, provider, child) {
              if (provider.error != null) {
                return _errorBanner(provider.error!);
              }
              return const SizedBox();
            },
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    final isOffline = message.toLowerCase().contains('internet') ||
        message.toLowerCase().contains('wi-fi') ||
        message.contains('इंटरनेट');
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
              message,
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

  Widget _buildRecentSearches(BuildContext context) {
    return Consumer<LiveTrackingProvider>(
      builder: (ctx, provider, child) {
        if (provider.trainHistory.isEmpty) return const SizedBox();
        final displayList = provider.trainHistory.take(10).toList();
        final hasMore = provider.trainHistory.length > 10;
        
        return SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('recent_searches'.tr(), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  if (hasMore)
                    GestureDetector(
                      onTap: () async {
                        final selectedTrainNo = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(builder: (_) => SearchHistoryListScreen(isLive: true)),
                        );
                        if (selectedTrainNo != null && context.mounted) {
                          setState(() => _trainNo = selectedTrainNo);
                          _trackTrain(context);
                        }
                      },
                      child: Text('view_more'.tr(), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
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
                      _trainNo = tNo;
                      _trackTrain(context);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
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
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(formattedDate, style: TextStyle(fontSize: 12, color: AppTheme.mutedColor(context))),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
