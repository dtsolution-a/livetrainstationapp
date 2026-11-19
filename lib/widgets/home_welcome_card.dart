import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Top of the home screen: greeting, the traveller's name, the station-master cartoon and the
/// "show over lock screen" switch, all in one soft card.
class HomeWelcomeCard extends StatelessWidget {
  final String greeting;
  final String name;
  final bool overLock;
  final ValueChanged<bool> onOverLock;
  final VoidCallback onProfile;

  const HomeWelcomeCard({
    super.key,
    required this.greeting,
    required this.name,
    required this.overLock,
    required this.onOverLock,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 172,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor(context)),
        gradient: LinearGradient(
          colors: isDark
              ? [theme.cardColor, theme.colorScheme.primary.withValues(alpha: 0.10)]
              : [AppTheme.mint.withValues(alpha: 0.45), theme.cardColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 0, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.displaySmall?.copyWith(height: 1.1),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.screen_lock_portrait_rounded, size: 15, color: theme.colorScheme.primary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'show_over_lock_screen'.tr(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              height: 1.15,
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.7,
                          child: Switch(
                            value: overLock,
                            onChanged: onOverLock,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: GestureDetector(
              onTap: onProfile,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 8, 6),
                child: Image.asset(
                  'assets/images/asw.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  cacheHeight: 420, // the file is large; decode it small
                  errorBuilder: (_, _, _) => Icon(Icons.train_rounded, size: 64, color: theme.colorScheme.primary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
