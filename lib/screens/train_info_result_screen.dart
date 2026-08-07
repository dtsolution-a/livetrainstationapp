import 'package:flutter/material.dart';
import '../models/train_info.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';

class TrainInfoResultScreen extends StatelessWidget {
  final TrainInfo data;

  const TrainInfoResultScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text('${data.trainNumber} - ${data.trainName}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data.fromStationCode, style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          Text(data.fromTime, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                        ],
                      ),
                      Icon(Icons.arrow_forward_rounded, color: AppTheme.mutedColor(context)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(data.toStationCode, style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          Text(data.toTime, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Divider(color: theme.dividerColor),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Travel Time', style: theme.textTheme.labelLarge?.copyWith(color: AppTheme.mutedColor(context))),
                      Text(data.travelTime, style: theme.textTheme.labelLarge),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Type', style: theme.textTheme.labelLarge?.copyWith(color: AppTheme.mutedColor(context))),
                      Text(data.type, style: theme.textTheme.labelLarge),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Train Route', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            ...data.route.map((stop) => _buildStopCard(context, stop)),
          ],
        ),
      ),
    );
  }

  Widget _buildStopCard(BuildContext context, RouteStop stop) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        margin: EdgeInsets.zero,
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stop.stationName, style: theme.textTheme.titleMedium),
                  Text(stop.stationCode, style: theme.textTheme.labelLarge?.copyWith(color: AppTheme.mutedColor(context))),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(stop.arrival == '--' ? 'Starts' : stop.arrival, style: theme.textTheme.titleMedium),
                Text('Day ${stop.day}', style: theme.textTheme.labelLarge?.copyWith(color: AppTheme.mutedColor(context))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
