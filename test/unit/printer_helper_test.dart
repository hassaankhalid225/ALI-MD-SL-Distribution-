import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:ali_pos_app/core/utils/printer_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
// ignore: implementation_imports
import 'package:printing/src/interface.dart';

/// Stands in for the Windows printing plugin.
class FakePrintingPlatform extends PrintingPlatform {
  FakePrintingPlatform({this.printers = const [], this.canList = true, this.neverFinish = false});

  final List<Printer> printers;
  final bool canList;
  final bool neverFinish;

  /// Printer URL of every job; null means the system print dialog was used.
  final List<String?> jobs = [];
  final List<bool> usedPrinterSettings = [];
  final List<LayoutCallback> layouts = [];

  @override
  Future<PrintingInfo> info() async =>
      PrintingInfo(directPrint: canList, canListPrinters: canList, canPrint: true);

  @override
  Future<List<Printer>> listPrinters() async => printers;

  @override
  Future<bool> layoutPdf(
    Printer? printer,
    LayoutCallback onLayout,
    String name,
    PdfPageFormat format,
    bool dynamicLayout,
    bool usePrinterSettings,
    OutputType outputType,
    bool forceCustomPrintPaper,
    bool windowsModernDialog,
  ) {
    jobs.add(printer?.url);
    usedPrinterSettings.add(usePrinterSettings);
    layouts.add(onLayout);
    if (neverFinish) return Completer<bool>().future;
    return Future.value(true);
  }

  @override
  Future<Printer?> pickPrinter(Rect bounds) async => null;

  @override
  Future<bool> sharePdf(Uint8List bytes, String filename, Rect bounds, String? subject, String? body,
          List<String>? emails) async =>
      true;

  @override
  Future<Uint8List> convertHtml(String html, String? baseUrl, PdfPageFormat format) async => Uint8List(0);

  @override
  Stream<PdfRaster> raster(Uint8List document, List<int>? pages, double dpi) => const Stream.empty();
}

const _brother = Printer(url: 'Brother HL-L3240CDW series', isDefault: false);
const _pdf = Printer(url: 'Microsoft Print to PDF', isDefault: true);
const _fax = Printer(url: 'Fax');

Future<Uint8List> _layout(PdfPageFormat format) async => Uint8List(0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('choosePrinter', () {
    test('uses the saved printer when it is still installed', () {
      expect(PrinterHelper.choosePrinter([_pdf, _brother, _fax], 'Brother HL-L3240CDW series'), _brother);
    });

    test('falls back to the Windows default printer', () {
      expect(PrinterHelper.choosePrinter([_brother, _pdf, _fax], 'Old printer'), _pdf);
      expect(PrinterHelper.choosePrinter([_brother, _pdf, _fax], null), _pdf);
    });

    test('uses the only printer, or none when it cannot decide', () {
      expect(PrinterHelper.choosePrinter([_brother], null), _brother);
      expect(PrinterHelper.choosePrinter([_brother, _fax], null), isNull);
      expect(PrinterHelper.choosePrinter([], null), isNull);
    });
  });

  group('printPdf', () {
    tearDown(() => PrinterHelper.printTimeout = const Duration(seconds: 40));

    test('sends each copy straight to the chosen printer', () async {
      final fake = FakePrintingPlatform(printers: [_pdf, _brother]);
      PrintingPlatform.instance = fake;

      final used = await PrinterHelper.printPdf(onLayout: _layout, name: 'A-1', copies: 2, printer: _brother);

      expect(used, _brother);
      expect(fake.jobs, ['Brother HL-L3240CDW series', 'Brother HL-L3240CDW series']);
      expect(fake.usedPrinterSettings, [true, true]);
    });

    test('uses the Windows default printer when none is given', () async {
      final fake = FakePrintingPlatform(printers: [_brother, _pdf]);
      PrintingPlatform.instance = fake;

      final used = await PrinterHelper.printPdf(onLayout: _layout, name: 'A-1');

      expect(used, _pdf);
      expect(fake.jobs, ['Microsoft Print to PDF']);
    });

    test('opens the system dialog when printers cannot be listed (web)', () async {
      final fake = FakePrintingPlatform(canList: false);
      PrintingPlatform.instance = fake;

      final used = await PrinterHelper.printPdf(onLayout: _layout, name: 'A-1', copies: 2);

      expect(used, isNull);
      expect(fake.jobs, [null]);
    });

    test('in the system dialog all copies go in one job (web)', () async {
      final fake = FakePrintingPlatform(canList: false);
      PrintingPlatform.instance = fake;
      Future<Uint8List> allCopies(PdfPageFormat format) async => Uint8List(2);

      await PrinterHelper.printPdf(onLayout: _layout, onLayoutAllCopies: allCopies, name: 'A-1', copies: 2);
      expect(fake.jobs, [null]);
      expect(await fake.layouts.single(PdfPageFormat.a4), hasLength(2));

      // One copy: the normal document
      await PrinterHelper.printPdf(onLayout: _layout, onLayoutAllCopies: allCopies, name: 'A-1');
      expect(await fake.layouts.last(PdfPageFormat.a4), isEmpty);
    });

    test('reports an error naming the printer when it never answers', () async {
      PrinterHelper.printTimeout = const Duration(milliseconds: 50);
      PrintingPlatform.instance = FakePrintingPlatform(printers: [_brother], neverFinish: true);

      await expectLater(
        PrinterHelper.printPdf(onLayout: _layout, name: 'A-1', printer: _brother),
        throwsA(predicate((e) => e.toString().contains('Brother HL-L3240CDW series'))),
      );
    });
  });
}
