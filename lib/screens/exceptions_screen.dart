import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../services/api_service.dart';
import '../models/train_exception.dart';
import '../theme/app_theme.dart';

class ExceptionsScreen extends StatefulWidget {
  const ExceptionsScreen({super.key});

  @override
  State<ExceptionsScreen> createState() => _ExceptionsScreenState();
}

class _ExceptionsScreenState extends State<ExceptionsScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String _error = '';
  List<TrainException> _allExceptions = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadExceptions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadExceptions() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });
      
      final today = DateFormat('dd-MM-yyyy').format(DateTime.now());
      final exceptions = await ApiService().getTrainExceptions(today);
      
      if (mounted) {
        setState(() {
          _allExceptions = exceptions;
          _isLoading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'err_generic'.tr();
          _isLoading = false;
        });
      }
    }
  }

  List<TrainException> _getFilteredList(String type) {
    if (type == 'CANCELLED') {
      return _allExceptions.where((e) => e.primaryType == 'CANCELLED').toList();
    } else if (type == 'PARTIALLY_CANCELLED') {
      return _allExceptions.where((e) => e.primaryType == 'PARTIALLY_CANCELLED').toList();
    } else if (type == 'DIVERTED') {
      return _allExceptions.where((e) => e.primaryType == 'DIVERTED').toList();
    } else if (type == 'RESCHEDULED') {
      return _allExceptions.where((e) => e.primaryType == 'RESCHEDULED').toList();
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('exceptions_title'.tr()),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Cancelled'),
            Tab(text: 'Part Cancelled'),
            Tab(text: 'Diverted'),
            Tab(text: 'Rescheduled'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: AppTheme.statusCancelled),
                      const SizedBox(height: 16),
                      Text(_error, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadExceptions,
                        child: Text('retry'.tr()),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(_getFilteredList('CANCELLED'), theme),
                    _buildList(_getFilteredList('PARTIALLY_CANCELLED'), theme),
                    _buildList(_getFilteredList('DIVERTED'), theme),
                    _buildList(_getFilteredList('RESCHEDULED'), theme),
                  ],
                ),
    );
  }

  Widget _buildList(List<TrainException> list, ThemeData theme) {
    if (list.isEmpty) {
      return Center(
        child: Text('no_trains_found'.tr()),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.trainNumber,
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Text(
                      item.startDate,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  item.trainName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(item.sourceStationCode, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.grey),
                    ),
                    Text(item.destinationStationCode, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getTypeColor(item.primaryType).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _getTypeColor(item.primaryType).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: _getTypeColor(item.primaryType)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.message,
                          style: TextStyle(
                            fontSize: 13,
                            color: _getTypeColor(item.primaryType),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getTypeColor(String type) {
    if (type == 'CANCELLED') return AppTheme.statusCancelled;
    if (type == 'PARTIALLY_CANCELLED') return Colors.orange;
    if (type == 'DIVERTED') return Colors.blue;
    if (type == 'RESCHEDULED') return Colors.purple;
    return Colors.grey;
  }
}
