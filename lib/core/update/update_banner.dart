import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_update_checker.dart';
import 'page_reload.dart';

/// Strip shown above every screen when a newer version of the program was
/// published while this browser tab was open.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(appUpdateProvider)) return const SizedBox.shrink();
    return Material(
      color: const Color(0xFFFDE68A),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.system_update_alt, color: Color(0xFF92400E)),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Hay una nueva versión del programa. Termine la venta en curso y pulse "Actualizar".',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
              ),
            ),
            FilledButton.icon(
              onPressed: reloadPage,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F172A)),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      ),
    );
  }
}
