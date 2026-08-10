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
import '../widgets/premium_text_field.dart';
import 'live_train_result_screen.dart';
import 'train_history_result_screen.dart';
import 'train_info_result_screen.dart';
import 'search_history_list_screen.dart';

String _today() {
  final now = DateTime.now();
  return '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
}

class LiveScreen extends StatefulWidget {
  final String? initialMode; 
  final String? initialQuery;
  final String? boardStationCode;
  final String? destStationCode;

  const LiveScreen({
    super.key, 
    this.initialMode, 
    this.initialQuery,
    this.boardStationCode,
    this.destStationCode,
  });

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _historyDateController = TextEditingController(text: _today());
  String _trainNo = '';
  String _historyTrainNo = '';
  DateTime? _selectedDate;

  String get _formattedDate {
    if (_selectedDate == null) return 'Auto (Live Running)';
    return '${_selectedDate!.day.toString().padLeft(2, '0')}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.year}';
  }
  
  String get _apiDate {
    if (_selectedDate == null) return '';
    return '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
  }

  static const _modes = ['train', 'history'];

  @override
  void initState() {
    super.initState();
    final initialTab = _modes.indexOf(widget.initialMode ?? 'train').clamp(0, 1);
    _tabController = TabController(length: 2, vsync: this, initialIndex: initialTab == -1 ? 0 : initialTab);

    final query = widget.initialQuery;
    if (query != null && query.isNotEmpty) {
      if (widget.initialMode == 'history') {
        _historyTrainNo = query;
      } else {
        _trainNo = query;
        if (RegExp(r'^\d{5}$').hasMatch(query)) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _trackTrain(context));
        }
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _historyDateController.dispose();
    super.dispose();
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

  Future<void> _trackTrain(BuildContext context) async {
    if (_trainNo.length != 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid 5-digit Train No')));
      return;
    }
    FocusScope.of(context).unfocus();
    
    final provider = context.read<LiveTrackingProvider>();
    final data = await provider.trackTrain(_trainNo, _apiDate);
    
    if (data != null && context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => LiveTrainResultScreen(
        initialData: data,
        trainNumber: _trainNo,
        date: data.date.isNotEmpty ? data.date : _apiDate,
        boardStationCode: widget.boardStationCode,
        destStationCode: widget.destStationCode,
        initialIsGpsEstimate: provider.isGpsEstimate,
      )));
    } else if (context.mounted) {
      // Intelligent fallback: if live tracking fails, fetch train route/schedule instead
      final info = await provider.getTrainInfo(_trainNo);
      if (info != null && context.mounted) {
        provider.clearLive(); 
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => TrainInfoResultScreen(data: info)));
      }
    }
  }

  Future<void> _trackHistory(BuildContext context) async {
    if (_historyTrainNo.length != 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid 5-digit Train No')));
      return;
    }
    FocusScope.of(context).unfocus();
    final date = _historyDateController.text.trim().isEmpty ? _today() : _historyDateController.text.trim();
    final data = await context.read<LiveTrackingProvider>().getTrainHistory(_historyTrainNo, date);
    if (data != null && context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => TrainHistoryResultScreen(data: data)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Status'),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: muted,
          indicatorColor: theme.colorScheme.primary,
          indicatorWeight: 3,
          labelStyle: theme.textTheme.titleMedium,
          unselectedLabelStyle: theme.textTheme.titleMedium,
          tabs: const [
            Tab(text: 'Live Train'),
            Tab(text: 'Train History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLiveTrainTab(),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildLiveTrainTab() {
    final theme = Theme.of(context);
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
                  // Autocomplete only reads `initialValue` once on creation,
                  // so rekey when we programmatically change _trainNo (e.g.
                  // tapping the active-alarm card) or the field's displayed
                  // text silently wouldn't update.
                  key: ValueKey('trainField-$_trainNo'),
                  label: 'Train Number or Name',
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
                            Text('Journey Date', style: TextStyle(fontSize: 12, color: AppTheme.mutedColor(context))),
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
                      text: 'Track Train',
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
          _buildRecentSearches(context, isLive: true),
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

  Widget _buildHistoryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          PremiumCard(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                TrainField(
                  label: 'Train Number or Name',
                  initialValue: _historyTrainNo,
                  onChanged: (v) => _historyTrainNo = v,
                ),
                const SizedBox(height: 16),
                PremiumTextField(
                  controller: _historyDateController,
                  labelText: 'Journey Date (DD-MM-YYYY)', 
                  prefixIcon: Icons.calendar_month_rounded,
                ),
                const SizedBox(height: 24),
                Consumer<LiveTrackingProvider>(
                  builder: (ctx, provider, child) => SizedBox(
                    width: double.infinity,
                    child: PremiumButton(
                      text: 'View History',
                      icon: Icons.history_rounded,
                      isLoading: provider.isLoading,
                      onPressed: () => _trackHistory(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildRecentSearches(context, isLive: false),
          const SizedBox(height: 24),
          Consumer<LiveTrackingProvider>(
            builder: (ctx, provider, child) {
              if (provider.error != null) return _errorBanner(provider.error!);
              return const SizedBox();
            },
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(color: AppTheme.statusCancelled.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
      child: Text(message, style: const TextStyle(color: AppTheme.statusCancelled, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildRecentSearches(BuildContext context, {required bool isLive}) {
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
                  Text('Recent Searches', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  if (hasMore)
                    GestureDetector(
                      onTap: () async {
                        final selectedTrainNo = await Navigator.push<String>(
                          context,
                          MaterialPageRoute(builder: (_) => SearchHistoryListScreen(isLive: isLive)),
                        );
                        if (selectedTrainNo != null) {
                          if (isLive) {
                            _trainNo = selectedTrainNo;
                            _trackTrain(context);
                          } else {
                            _historyTrainNo = selectedTrainNo;
                            _trackHistory(context);
                          }
                        }
                      },
                      child: Text('View more', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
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
                  final tName = parts.length > 1 ? parts[1] : 'Unknown Train';
                  final tDate = parts.length > 2 ? parts[2] : '';
                  
                  String formattedDate = tDate;
                  try {
                    if (tDate.contains('-')) {
                       final dt = DateTime.parse(tDate);
                       const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                       formattedDate = '${dt.day} ${months[dt.month - 1]}';
                    }
                  } catch (_) {}

                  return InkWell(
                    onTap: () {
                      if (isLive) {
                        _trainNo = tNo;
                        _trackTrain(context);
                      } else {
                        _historyTrainNo = tNo;
                        _trackHistory(context);
                      }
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

