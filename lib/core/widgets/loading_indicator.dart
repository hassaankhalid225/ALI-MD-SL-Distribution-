import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../extensions/build_context_extensions.dart';

class LoadingIndicator extends StatelessWidget {
  final String? label;

  const LoadingIndicator({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(primary),
            strokeWidth: 2.5,
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            Text(label!, style: TextStyle(color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)),
          ],
        ],
      ),
    );
  }
}
