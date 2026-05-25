import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/constants.dart';
import '../core/date_time_utils.dart';
import '../core/file_utils.dart';
import '../data/models/cylinder_inspection.dart';

class GeneratedPdf {
  GeneratedPdf({required this.path, required this.textSnapshot});

  final String path;
  final String textSnapshot;
}

class PdfService {
  PdfService({required Directory rootDirectory})
    : _rootDirectory = rootDirectory;

  final Directory _rootDirectory;

  Future<GeneratedPdf> generate(CylinderInspection inspection) async {
    final pdf = pw.Document();
    final text = StringBuffer();
    final logo = await _loadLogo();
    final theme = await _loadPdfTheme();

    void collect(String value) => text.writeln(value);
    void collectAll(Iterable<String> values) {
      for (final value in values) {
        collect(value);
      }
    }

    collect(pdfReportTitle);
    collect(inspection.documentNumber);
    collect(inspection.clientName);
    collect(inspection.workOrderNumber);
    collect(inspection.cylinderSerialNumber);
    collect('Private & confidential');
    collect('Purpose of Inspection');
    collect(fixedPurposeText);
    collect('Equipment Details');
    collect('Visual Inspection Findings');
    collect('Measured Observations');
    collect('Failure Analysis');
    collect('Photographic Evidence');
    collect('Recommended Repairs');
    collect('Preventative Recommendations');
    collect('Conclusion');
    collect('Technician Signoff');
    collect('Client Signoff');
    if (inspection.criticalCount > 0) collect(criticalWarningText);
    if (inspection.isBeyondEconomicalRepair) {
      collect('Beyond Economical Repair');
    }
    if (inspection.clientSignatureSkipped) {
      collect(
        'Client signature not obtained - ${inspection.clientSignatureSkipReason}',
      );
    }
    collectAll(inspection.visualFindings.map((item) => item.itemLabel));
    collectAll(inspection.measurements.map((item) => item.itemLabel));
    collectAll(inspection.failureAnalysis.selectedCauses);
    collectAll(inspection.failureAnalysis.customCauses);
    collectAll(
      inspection.recommendedRepairs
          .where((repair) => repair.selected)
          .map((repair) => repair.displayText),
    );
    collectAll(
      inspection.preventativeRecommendations
          .where((item) => item.isIncluded)
          .map((item) => item.text),
    );
    collectAll(inspection.customPreventativeRecommendations);
    collect(inspection.conclusionExplanation);

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.fromLTRB(36, 40, 36, 44),
          theme: theme,
          buildBackground: (context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: PdfColors.white),
          ),
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Private & confidential',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ),
        build: (context) => [
          _cover(inspection, logo),
          _warningBlocks(inspection),
          _section('Purpose of Inspection', [
            pw.Text(fixedPurposeText),
            if (inspection.purposeNotes.trim().isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Text(inspection.purposeNotes),
            ],
          ]),
          _equipment(inspection),
          _visualFindings(inspection),
          _measurements(inspection),
          _failureAnalysis(inspection),
          _photoEvidence(inspection),
          _repairs(inspection),
          _preventative(inspection),
          _conclusion(inspection),
          _signatures(inspection),
          _mediaSummary(inspection),
        ],
      ),
    );

    final filename =
        'CTS_Hydraulic_Cylinder_Inspection_Report_${FileUtils.sanitizeFilePart(inspection.documentNumber)}_${FileUtils.sanitizeFilePart(inspection.clientName, fallback: 'client')}_${FileUtils.sanitizeFilePart(inspection.workOrderNumber, fallback: 'work_order')}.pdf';
    final reports = Directory('${_rootDirectory.path}/reports');
    await reports.create(recursive: true);
    final file = File('${reports.path}/$filename');
    await file.writeAsBytes(await pdf.save(), flush: true);
    return GeneratedPdf(path: file.path, textSnapshot: text.toString());
  }

  Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final data = await rootBundle.load(logoAssetPath);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      final logoFile = File(logoAssetPath);
      if (await logoFile.exists()) {
        return pw.MemoryImage(await logoFile.readAsBytes());
      }
      return null;
    }
  }

  Future<pw.ThemeData> _loadPdfTheme() async {
    try {
      final regular = pw.Font.ttf(await _fontData('Inter-Regular.ttf'));
      final bold = pw.Font.ttf(await _fontData('Inter-SemiBold.ttf'));
      return pw.ThemeData.withFont(base: regular, bold: bold);
    } catch (_) {
      return pw.ThemeData.base();
    }
  }

  Future<ByteData> _fontData(String filename) async {
    final assetPath = 'assets/fonts/$filename';
    try {
      return await rootBundle.load(assetPath);
    } catch (_) {
      final bytes = await File(assetPath).readAsBytes();
      return ByteData.sublistView(Uint8List.fromList(bytes));
    }
  }

  pw.Widget _cover(CylinderInspection inspection, pw.MemoryImage? logo) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 16),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.Image(logo, width: 150, height: 60, fit: pw.BoxFit.contain)
              else
                pw.Text(
                  'CTS',
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.orange800,
                  ),
                ),
              pw.Text(
                'Status: ${inspection.status.label}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            pdfReportTitle,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          _kvGrid({
            'Document / Report Number': inspection.documentNumber,
            'Client / Customer': inspection.clientName,
            'Project / Machine': inspection.projectMachine,
            'Work Order Number': inspection.workOrderNumber,
            if (inspection.customerReference.trim().isNotEmpty)
              'Customer Reference / PO': inspection.customerReference,
            'Cylinder Type': inspection.cylinderType,
            'Cylinder Serial Number': inspection.cylinderSerialNumber,
            'Asset / Equipment': inspection.assetEquipmentName,
            'Location / Site': inspection.locationSite,
            'Inspected By': inspection.technicianName,
            'Servicing Shop': inspection.servicingShop,
            'Inspection Date': DateTimeUtils.display(
              inspection.inspectionDateTime,
            ),
            'Completed Date': DateTimeUtils.display(inspection.completedAt),
            if (inspection.emailedAt != null)
              'Emailed Date': DateTimeUtils.display(inspection.emailedAt),
            'Flagged Findings': inspection.flaggedFindingCount.toString(),
            'Critical Findings': inspection.criticalCount.toString(),
            'Photo Count': inspection.photos.length.toString(),
          }),
        ],
      ),
    );
  }

  pw.Widget _warningBlocks(CylinderInspection inspection) {
    final widgets = <pw.Widget>[];
    if (inspection.criticalCount > 0) {
      widgets.add(_warningBox(criticalWarningText, PdfColors.red800));
    }
    if (inspection.isBeyondEconomicalRepair) {
      widgets.add(
        _warningBox(
          'Beyond Economical Repair condition selected. Review replacement or major repair path before return to service.',
          PdfColors.orange800,
        ),
      );
    }
    return pw.Column(children: widgets);
  }

  pw.Widget _equipment(CylinderInspection inspection) {
    final equipment = inspection.equipmentDetails;
    return _section('Equipment Details', [
      _kvGrid({
        'Cylinder Type': equipment.cylinderType,
        'Bore Size': '${equipment.boreSize} ${equipment.boreSizeUnit}',
        'Rod Diameter': '${equipment.rodDiameter} ${equipment.rodDiameterUnit}',
        'Stroke Length':
            '${equipment.strokeLength} ${equipment.strokeLengthUnit}',
        'Working Pressure':
            '${equipment.workingPressure} ${equipment.pressureUnit}',
        'OEM / Manufacturer': equipment.oemManufacturer,
        'Machine Application': equipment.machineApplication,
        'Cylinder Serial Number': equipment.cylinderSerialNumber,
        'Clevis and Bearings': equipment.clevisAndBearings,
      }),
      _photosFor(inspection, 'equipment_details'),
    ]);
  }

  pw.Widget _visualFindings(CylinderInspection inspection) {
    return _section('Visual Inspection Findings', [
      _table(
        ['Category', 'Finding', 'Condition', 'Comment'],
        inspection.visualFindings
            .map(
              (finding) => [
                finding.category,
                finding.itemLabel,
                finding.conditionRating?.label ?? '',
                finding.comment,
              ],
            )
            .toList(),
      ),
      for (final finding in inspection.visualFindings)
        _photosFor(inspection, 'visual_inspection', itemKey: finding.itemKey),
    ]);
  }

  pw.Widget _measurements(CylinderInspection inspection) {
    return _section('Measured Observations', [
      _table(
        ['Measurement', 'Value', 'Unit', 'Tolerance', 'Result', 'Notes'],
        inspection.measurements
            .map(
              (measurement) => [
                measurement.itemLabel,
                measurement.isNA || measurement.isNotMeasured
                    ? 'N/A / Not Measured'
                    : measurement.measuredValue,
                measurement.unit,
                measurement.toleranceSpec,
                measurement.result.label,
                measurement.notes,
              ],
            )
            .toList(),
      ),
    ]);
  }

  pw.Widget _failureAnalysis(CylinderInspection inspection) {
    final failure = inspection.failureAnalysis;
    return _section('Failure Analysis', [
      _paragraph('Observed Failure', failure.observedFailure),
      _paragraph(
        'Possible Causes',
        [...failure.selectedCauses, ...failure.customCauses].join(', '),
      ),
      _paragraph('Probable Primary Cause', failure.probablePrimaryCause),
      _paragraph(
        'Technical Analysis Summary',
        failure.technicalAnalysisSummary,
      ),
    ]);
  }

  pw.Widget _photoEvidence(CylinderInspection inspection) {
    return _section('Photographic Evidence', [
      for (final prompt in inspection.photoPrompts)
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '${prompt.label}: ${prompt.applicable ? 'Applicable' : 'Not Applicable'}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            _photosFor(
              inspection,
              'photographic_evidence',
              itemKey: prompt.itemKey,
            ),
          ],
        ),
    ]);
  }

  pw.Widget _repairs(CylinderInspection inspection) {
    final repairs = inspection.recommendedRepairs
        .where((repair) => repair.selected)
        .map((repair) => [repair.displayText, repair.notes])
        .toList();
    return _section('Recommended Repairs', [
      if (repairs.isEmpty)
        pw.Text('No repair recommendations selected.')
      else
        _table(['Recommendation', 'Notes'], repairs),
    ]);
  }

  pw.Widget _preventative(CylinderInspection inspection) {
    final rows = [
      ...inspection.preventativeRecommendations
          .where((item) => item.isIncluded)
          .map((item) => item.text),
      ...inspection.customPreventativeRecommendations,
    ];
    return _section(
      'Preventative Recommendations',
      rows.map((item) => pw.Bullet(text: item)).toList(),
    );
  }

  pw.Widget _conclusion(CylinderInspection inspection) {
    return _section('Conclusion', [
      _paragraph(
        'Final Condition Decision',
        inspection.finalConclusion?.label ?? '',
      ),
      _paragraph('Final Explanation', inspection.conclusionExplanation),
    ]);
  }

  pw.Widget _signatures(CylinderInspection inspection) {
    final tech = inspection.signatureFor(SignatureType.technician);
    final client = inspection.signatureFor(SignatureType.client);
    return _section('Technician and Client Signatures', [
      _signatureBlock('Technician Signoff', tech),
      pw.SizedBox(height: 12),
      if (client != null)
        _signatureBlock('Client Signoff', client)
      else
        _warningBox(
          'Client signature not obtained - ${inspection.clientSignatureSkipReason}',
          PdfColors.grey800,
        ),
    ]);
  }

  pw.Widget _mediaSummary(CylinderInspection inspection) {
    return _section('Media Summary', [
      if (inspection.photos.isEmpty)
        pw.Text('No photos attached.')
      else
        _table(
          ['Section', 'Item', 'Caption', 'Captured'],
          inspection.photos
              .map(
                (photo) => [
                  photo.sectionKey,
                  photo.itemKey,
                  photo.caption,
                  DateTimeUtils.display(photo.capturedAt),
                ],
              )
              .toList(),
        ),
    ]);
  }

  pw.Widget _signatureBlock(String title, SignatureRecord? signature) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (signature == null)
            pw.Text('Not signed')
          else ...[
            pw.Text('Name: ${signature.printedName}'),
            if (signature.titlePosition.trim().isNotEmpty)
              pw.Text('Title / Position: ${signature.titlePosition}'),
            pw.Text('Signed At: ${DateTimeUtils.display(signature.signedAt)}'),
            pw.SizedBox(height: 6),
            _image(signature.signatureFilePath, width: 180, height: 70),
          ],
        ],
      ),
    );
  }

  pw.Widget _photosFor(
    CylinderInspection inspection,
    String sectionKey, {
    String? itemKey,
  }) {
    final photos = inspection.photos.where(
      (photo) =>
          photo.sectionKey == sectionKey &&
          (itemKey == null || photo.itemKey == itemKey),
    );
    if (photos.isEmpty) return pw.SizedBox();
    return pw.Wrap(
      spacing: 10,
      runSpacing: 10,
      children: photos
          .map(
            (photo) => pw.Container(
              width: 150,
              padding: const pw.EdgeInsets.all(6),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _image(photo.filePath, width: 138, height: 96),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    photo.caption,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  pw.Widget _image(
    String path, {
    required double width,
    required double height,
  }) {
    try {
      final file = File(path);
      if (!file.existsSync()) return pw.SizedBox(width: width, height: height);
      return pw.Image(
        pw.MemoryImage(file.readAsBytesSync()),
        width: width,
        height: height,
        fit: pw.BoxFit.contain,
      );
    } catch (_) {
      return pw.SizedBox(width: width, height: height);
    }
  }

  pw.Widget _section(String title, List<pw.Widget> children) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 18),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  pw.Widget _kvGrid(Map<String, String> values) {
    final rows = values.entries
        .map(
          (entry) => [
            pw.Text(
              entry.key,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
            pw.Text(entry.value, style: const pw.TextStyle(fontSize: 9)),
          ],
        )
        .toList();
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: const {
        0: pw.FlexColumnWidth(1.1),
        1: pw.FlexColumnWidth(1.8),
      },
      children: rows
          .map(
            (row) => pw.TableRow(
              children: row
                  .map(
                    (cell) => pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: cell,
                    ),
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  pw.Widget _table(List<String> headers, List<List<String>> rows) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellAlignment: pw.Alignment.centerLeft,
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      border: pw.TableBorder.all(color: PdfColors.grey300),
      cellPadding: const pw.EdgeInsets.all(4),
    );
  }

  pw.Widget _paragraph(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(value),
        ],
      ),
    );
  }

  pw.Widget _warningBox(String message, PdfColor color) {
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: color),
        color: PdfColors.grey100,
      ),
      child: pw.Text(
        message,
        style: pw.TextStyle(color: color, fontWeight: pw.FontWeight.bold),
      ),
    );
  }
}
