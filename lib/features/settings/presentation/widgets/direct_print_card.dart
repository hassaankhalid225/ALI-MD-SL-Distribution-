import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/web/file_download.dart';
import '../../../../core/widgets/app_feedback.dart';

/// Explains how to print in the browser without Chrome's own print window,
/// and downloads the small program that creates the desktop icon for it.
class DirectPrintCard extends StatelessWidget {
  const DirectPrintCard({super.key});

  /// Served by the web site (web/impresion-directa.bat).
  static const setupFile = 'impresion-directa.bat';

  /// What the desktop icon runs, for shops that prefer to create it by hand.
  static String manualShortcutLine(String appUrl) =>
      '"C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe" --kiosk-printing --no-first-run '
      '--user-data-dir=C:\\ALI-MD-SL-Navegador --app=$appUrl';

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    final manualLine = manualShortcutLine(Uri.base.origin);
    const muted = Color(0xFF475569);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.print_outlined, size: 18, color: Color(0xFF1D4ED8)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Impresión directa (sin la ventana de Chrome)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: Color(0xFF1E3A8A)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'En el navegador, al pulsar Imprimir, Chrome abre su propia ventana con la factura otra vez. '
            'Para que la factura salga directamente por la impresora, abra el programa con el icono '
            '"ALI MD SL" del escritorio. Se crea una sola vez en cada ordenador:',
            style: TextStyle(fontSize: 12, color: muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          const Text(
            '1. Pulse "Descargar" y abra el archivo descargado. Si Chrome pregunta, elija "Conservar"; '
            'si Windows avisa, elija "Ejecutar" (o "Más información" → "Ejecutar de todas formas").\n'
            '2. Aparece el icono "ALI MD SL" en el escritorio y el programa se abre. Use siempre ese icono.\n'
            '3. La factura sale por la impresora predeterminada de Windows: compruebe que sea la correcta '
            '(Configuración → Impresoras).',
            style: TextStyle(fontSize: 12, color: muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => downloadUrl(setupFile, 'ALI-MD-SL-impresion-directa.bat'),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Descargar'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: manualLine));
                  if (context.mounted) {
                    AppFeedback.showSuccess(
                      context,
                      'Copiado. Clic derecho en el escritorio → Nuevo → Acceso directo, y pegue el texto.',
                    );
                  }
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copiar para crear el icono a mano'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
