import 'dart:io';

import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'data/models/cylinder_inspection.dart';
import 'services/app_services.dart';
import 'widgets/app_shell.dart';
import 'widgets/condition_selector.dart';
import 'widgets/photo_grid.dart';
import 'widgets/section_card.dart';
import 'widgets/signature_block.dart';
import 'widgets/status_badge.dart';

class CtsHydraulicCylinderInspectionApp extends StatelessWidget {
  const CtsHydraulicCylinderInspectionApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: buildCtsTheme(Brightness.light),
      darkTheme: buildCtsTheme(Brightness.dark),
      home: DashboardScreen(services: services),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final searchController = TextEditingController();
  List<CylinderInspection> inspections = <CylinderInspection>[];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final result = await widget.services.repository.searchInspections(
      searchController.text,
    );
    if (mounted) setState(() => inspections = result);
  }

  Future<void> _newInspection() async {
    final inspection = await widget.services.repository.createInspection();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InspectionFormScreen(
          services: widget.services,
          inspectionId: inspection.id,
        ),
      ),
    );
    await _reload();
  }

  Future<void> _openInspection(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            InspectionFormScreen(services: widget.services, inspectionId: id),
      ),
    );
    await _reload();
  }

  Future<void> _duplicateFirst() async {
    if (inspections.isEmpty) return;
    await widget.services.repository.duplicateInspection(inspections.first.id);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Duplicate created')));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final draft = inspections
        .where((item) => item.status == InspectionStatus.draft)
        .length;
    final complete = inspections
        .where((item) => item.status == InspectionStatus.complete)
        .length;
    final emailed = inspections
        .where((item) => item.status == InspectionStatus.emailed)
        .length;
    final critical = inspections.where((item) => item.criticalCount > 0).length;
    return Scaffold(
      body: Column(
        children: [
          AppHeader(
            trailing: FilledButton.icon(
              key: const ValueKey('new-inspection-button'),
              onPressed: _newInspection,
              icon: const Icon(Icons.add),
              label: const Text('New Cylinder Inspection'),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('dashboard-search'),
                          controller: searchController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search),
                            labelText: 'Search inspections',
                          ),
                          onChanged: (_) => _reload(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('duplicate-first-inspection'),
                        onPressed: inspections.isEmpty ? null : _duplicateFirst,
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Duplicate Selected'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _Metric(label: 'Draft', value: draft),
                      _Metric(label: 'Complete', value: complete),
                      _Metric(label: 'Emailed', value: emailed),
                      _Metric(
                        label: 'Critical / Beyond Economical Repair',
                        value: critical,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: inspections.isEmpty
                        ? const Center(child: Text('No inspections saved yet.'))
                        : ListView.separated(
                            itemCount: inspections.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final inspection = inspections[index];
                              return Card(
                                child: ListTile(
                                  onTap: () => _openInspection(inspection.id),
                                  leading: StatusBadge.forInspection(
                                    inspection.status,
                                  ),
                                  title: Text(
                                    '${inspection.clientName.isEmpty ? 'Cylinder inspection' : inspection.clientName} · ${inspection.workOrderNumber}',
                                  ),
                                  subtitle: Text(
                                    '${inspection.documentNumber} · ${inspection.cylinderSerialNumber} · ${inspection.technicianName}',
                                  ),
                                  trailing: Text(
                                    '${inspection.photoCountForList} photos',
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$value', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}

class InspectionFormScreen extends StatefulWidget {
  const InspectionFormScreen({
    super.key,
    required this.services,
    required this.inspectionId,
    this.initialInspection,
  });

  final AppServices services;
  final String inspectionId;
  final CylinderInspection? initialInspection;

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  CylinderInspection? inspection;
  int selectedSection = 0;
  final customRepairController = TextEditingController();
  final customPreventionController = TextEditingController();
  final emailController = TextEditingController();

  static const sections = [
    ('Header', Icons.assignment_outlined, 'header'),
    ('Purpose', Icons.info_outline, 'purpose'),
    ('Equipment', Icons.precision_manufacturing_outlined, 'equipment'),
    ('Visual', Icons.visibility_outlined, 'visual'),
    ('Measurements', Icons.straighten_outlined, 'measurements'),
    ('Failure', Icons.analytics_outlined, 'failure'),
    ('Photos', Icons.photo_library_outlined, 'photos'),
    ('Repairs', Icons.build_outlined, 'repairs'),
    ('Prevention', Icons.shield_outlined, 'prevention'),
    ('Conclusion', Icons.fact_check_outlined, 'conclusion'),
    ('Review', Icons.checklist_outlined, 'review'),
    ('Signatures', Icons.draw_outlined, 'signatures'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialInspection != null) {
      inspection = widget.initialInspection;
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    customRepairController.dispose();
    customPreventionController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await widget.services.repository.getInspection(
      widget.inspectionId,
    );
    if (mounted) setState(() => inspection = loaded);
  }

  Future<void> _save({bool preserveEmailedState = false}) async {
    final current = inspection;
    if (current == null) return;
    await widget.services.repository.saveInspection(
      current,
      preserveEmailedState: preserveEmailedState,
    );
  }

  void _setSection(int index) {
    _save();
    setState(() => selectedSection = index);
  }

  @override
  Widget build(BuildContext context) {
    final current = inspection;
    if (current == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${current.documentNumber} · Status: ${current.status.label}',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(child: StatusBadge.forInspection(current.status)),
          ),
        ],
      ),
      body: Row(
        children: [
          SizedBox(
            width: 212,
            child: ListView.builder(
              key: const ValueKey('section-nav-list'),
              padding: const EdgeInsets.all(10),
              itemCount: sections.length,
              itemBuilder: (context, index) {
                final section = sections[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: FilledButton.tonalIcon(
                    key: ValueKey('nav-${section.$3}'),
                    onPressed: () => _setSection(index),
                    icon: Icon(section.$2),
                    label: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(section.$1),
                    ),
                  ),
                );
              },
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: ListView(
              key: ValueKey('section-body-$selectedSection'),
              padding: const EdgeInsets.all(18),
              children: [_sectionBody(current)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionBody(CylinderInspection inspection) {
    return switch (selectedSection) {
      0 => _header(inspection),
      1 => _purpose(inspection),
      2 => _equipment(inspection),
      3 => _visual(inspection),
      4 => _measurements(inspection),
      5 => _failure(inspection),
      6 => _photoEvidence(inspection),
      7 => _repairs(inspection),
      8 => _prevention(inspection),
      9 => _conclusion(inspection),
      10 => _review(inspection),
      11 => _signatures(inspection),
      _ => _header(inspection),
    };
  }

  Widget _header(CylinderInspection inspection) {
    return SectionCard(
      title: 'Job / Client / Cylinder Header',
      subtitle: 'Document / Report Number: ${inspection.documentNumber}',
      child: _grid([
        _field(
          'field-clientName',
          'Client / Customer',
          inspection.clientName,
          (value) => inspection.clientName = value,
        ),
        _field(
          'field-projectMachine',
          'Project / Machine',
          inspection.projectMachine,
          (value) => inspection.projectMachine = value,
        ),
        _field(
          'field-workOrderNumber',
          'Work Order Number',
          inspection.workOrderNumber,
          (value) => inspection.workOrderNumber = value,
        ),
        _field(
          'field-customerReference',
          'Customer Reference / PO / Job Number',
          inspection.customerReference,
          (value) => inspection.customerReference = value,
        ),
        _field(
          'field-assetEquipmentName',
          'Asset / Equipment Name',
          inspection.assetEquipmentName,
          (value) => inspection.assetEquipmentName = value,
        ),
        _field(
          'field-locationSite',
          'Location / Site',
          inspection.locationSite,
          (value) => inspection.locationSite = value,
        ),
        _field(
          'field-technicianName',
          'Inspected By / Technician Name',
          inspection.technicianName,
          (value) => inspection.technicianName = value,
        ),
        _field(
          'field-servicingShop',
          'Servicing Shop',
          inspection.servicingShop,
          (value) => inspection.servicingShop = value,
        ),
        _field('field-cylinderType', 'Cylinder Type', inspection.cylinderType, (
          value,
        ) {
          inspection.cylinderType = value;
          inspection.equipmentDetails.cylinderType = value;
        }),
        _field(
          'field-cylinderSerialNumber',
          'Cylinder Serial No.',
          inspection.cylinderSerialNumber,
          (value) {
            inspection.cylinderSerialNumber = value;
            inspection.equipmentDetails.cylinderSerialNumber = value;
          },
        ),
      ]),
    );
  }

  Widget _purpose(CylinderInspection inspection) {
    return SectionCard(
      title: 'Purpose of Inspection',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(fixedPurposeText),
          const SizedBox(height: 14),
          _field(
            'purpose-notes',
            'Optional purpose notes',
            inspection.purposeNotes,
            (value) => inspection.purposeNotes = value,
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  Widget _equipment(CylinderInspection inspection) {
    final equipment = inspection.equipmentDetails;
    return SectionCard(
      title: 'Equipment Details',
      child: Column(
        children: [
          _grid([
            _field(
              'equipment-cylinderType',
              'Cylinder Type',
              equipment.cylinderType,
              (value) => equipment.cylinderType = value,
            ),
            _field(
              'equipment-boreSize',
              'Bore Size',
              equipment.boreSize,
              (value) => equipment.boreSize = value,
            ),
            _field(
              'equipment-rodDiameter',
              'Rod Diameter',
              equipment.rodDiameter,
              (value) => equipment.rodDiameter = value,
            ),
            _field(
              'equipment-strokeLength',
              'Stroke Length',
              equipment.strokeLength,
              (value) => equipment.strokeLength = value,
            ),
            _field(
              'equipment-workingPressure',
              'Working Pressure',
              equipment.workingPressure,
              (value) => equipment.workingPressure = value,
            ),
            _field(
              'equipment-oemManufacturer',
              'OEM / Manufacturer',
              equipment.oemManufacturer,
              (value) => equipment.oemManufacturer = value,
            ),
            _field(
              'equipment-machineApplication',
              'Machine Application',
              equipment.machineApplication,
              (value) => equipment.machineApplication = value,
            ),
            _field(
              'equipment-clevisAndBearings',
              'Clevis and Bearings',
              equipment.clevisAndBearings,
              (value) => equipment.clevisAndBearings = value,
            ),
          ]),
          const SizedBox(height: 12),
          PhotoGrid(
            sectionKey: 'equipment_details',
            itemKey: 'equipment_details',
            photos: inspection.photosFor(
              'equipment_details',
              'equipment_details',
            ),
            onCamera: () => _addPhoto('equipment_details', 'equipment_details'),
            onGallery: () => _addPhoto(
              'equipment_details',
              'equipment_details',
              fromGallery: true,
            ),
            onDelete: _deletePhoto,
          ),
        ],
      ),
    );
  }

  Widget _visual(CylinderInspection inspection) {
    return SectionCard(
      title: 'Visual Inspection Findings',
      child: Column(
        children: [
          for (final finding in inspection.visualFindings)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${finding.category}: ${finding.itemLabel}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    ConditionSelector(
                      keyPrefix: 'condition-${finding.itemKey}',
                      value: finding.conditionRating,
                      onChanged: (rating) {
                        setState(() => finding.conditionRating = rating);
                        _save();
                      },
                    ),
                    const SizedBox(height: 10),
                    _field(
                      'finding-comment-${finding.itemKey}',
                      'Comment',
                      finding.comment,
                      (value) => finding.comment = value,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 10),
                    PhotoGrid(
                      sectionKey: 'visual_inspection',
                      itemKey: finding.itemKey,
                      photos: inspection.photosFor(
                        'visual_inspection',
                        finding.itemKey,
                      ),
                      onCamera: () => _addPhoto(
                        'visual_inspection',
                        finding.itemKey,
                        caption: '${finding.itemLabel} evidence',
                      ),
                      onGallery: () => _addPhoto(
                        'visual_inspection',
                        finding.itemKey,
                        caption: '${finding.itemLabel} evidence',
                        fromGallery: true,
                      ),
                      onDelete: _deletePhoto,
                    ),
                  ],
                ),
              ),
            ),
          if (inspection.criticalCount > 0)
            CheckboxListTile(
              key: const ValueKey('critical-acknowledged'),
              value: inspection.criticalAcknowledged,
              onChanged: (value) {
                setState(
                  () => inspection.criticalAcknowledged = value ?? false,
                );
                _save();
              },
              title: const Text(criticalWarningText),
            ),
        ],
      ),
    );
  }

  Widget _measurements(CylinderInspection inspection) {
    return SectionCard(
      title: 'Measured Observations',
      child: Column(
        children: [
          for (final measurement in inspection.measurements)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      measurement.itemLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    _grid([
                      _field(
                        'measurement-value-${measurement.itemKey}',
                        'Measured value',
                        measurement.measuredValue,
                        (value) => measurement.measuredValue = value,
                      ),
                      _field(
                        'measurement-tolerance-${measurement.itemKey}',
                        'Tolerance / spec',
                        measurement.toleranceSpec,
                        (value) => measurement.toleranceSpec = value,
                      ),
                      _field(
                        'measurement-notes-${measurement.itemKey}',
                        'Notes',
                        measurement.notes,
                        (value) => measurement.notes = value,
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _measurementChip(
                          measurement,
                          MeasurementResult.pass,
                          'pass',
                        ),
                        _measurementChip(
                          measurement,
                          MeasurementResult.monitor,
                          'monitor',
                        ),
                        _measurementChip(
                          measurement,
                          MeasurementResult.fail,
                          'fail',
                        ),
                        _measurementChip(
                          measurement,
                          MeasurementResult.critical,
                          'critical',
                        ),
                        _measurementChip(
                          measurement,
                          MeasurementResult.notApplicable,
                          'not-applicable',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _failure(CylinderInspection inspection) {
    final failure = inspection.failureAnalysis;
    return SectionCard(
      title: 'Failure Analysis',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            'failure-observed',
            'Observed Failure',
            failure.observedFailure,
            (value) => failure.observedFailure = value,
            maxLines: 4,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cause in standardPossibleCauses)
                FilterChip(
                  key: ValueKey('cause-$cause'),
                  selected: failure.selectedCauses.contains(cause),
                  label: Text(cause),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        failure.selectedCauses.add(cause);
                      } else {
                        failure.selectedCauses.remove(cause);
                      }
                    });
                    _save();
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          _field('failure-customCause', 'Custom possible cause', '', (value) {
            failure.customCauses
              ..clear()
              ..add(value);
          }),
          const SizedBox(height: 14),
          _field(
            'failure-primary',
            'Probable Primary Cause',
            failure.probablePrimaryCause,
            (value) => failure.probablePrimaryCause = value,
          ),
          const SizedBox(height: 14),
          _field(
            'failure-summary',
            'Technical Analysis Summary',
            failure.technicalAnalysisSummary,
            (value) => failure.technicalAnalysisSummary = value,
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  Widget _photoEvidence(CylinderInspection inspection) {
    return SectionCard(
      title: 'Photographic Evidence',
      child: Column(
        children: [
          for (final prompt in inspection.photoPrompts)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      value: prompt.applicable,
                      onChanged: (value) {
                        setState(() => prompt.applicable = value);
                        _save();
                      },
                      title: Text(prompt.label),
                      subtitle: const Text('Applicable'),
                    ),
                    PhotoGrid(
                      sectionKey: 'photographic_evidence',
                      itemKey: prompt.itemKey,
                      photos: inspection.photosFor(
                        'photographic_evidence',
                        prompt.itemKey,
                      ),
                      onCamera: () => _addPhoto(
                        'photographic_evidence',
                        prompt.itemKey,
                        caption: prompt.label,
                      ),
                      onGallery: () => _addPhoto(
                        'photographic_evidence',
                        prompt.itemKey,
                        caption: prompt.label,
                        fromGallery: true,
                      ),
                      onDelete: _deletePhoto,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _repairs(CylinderInspection inspection) {
    return SectionCard(
      title: 'Recommended Repairs',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final repair in inspection.recommendedRepairs.where(
            (item) => item.repairType != 'Custom',
          ))
            CheckboxListTile(
              key: ValueKey('repair-${repair.repairType}'),
              value: repair.selected,
              onChanged: (value) {
                setState(() => repair.selected = value ?? false);
                _save();
              },
              title: Text(repair.repairType),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('repair-custom'),
                  controller: customRepairController,
                  decoration: const InputDecoration(
                    labelText: 'Custom repair recommendation',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                key: const ValueKey('add-custom-repair'),
                onPressed: () {
                  if (customRepairController.text.trim().isEmpty) return;
                  setState(() {
                    inspection.recommendedRepairs.add(
                      RecommendedRepair(
                        inspectionId: inspection.id,
                        repairType: 'Custom',
                        customRepairText: customRepairController.text.trim(),
                        selected: true,
                        createdAt: DateTime.now(),
                      ),
                    );
                    customRepairController.clear();
                  });
                  _save();
                },
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _prevention(CylinderInspection inspection) {
    return SectionCard(
      title: 'Preventative Recommendations',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final recommendation in inspection.preventativeRecommendations)
            CheckboxListTile(
              value: recommendation.isIncluded,
              onChanged: (value) {
                setState(() => recommendation.isIncluded = value ?? true);
                _save();
              },
              title: Text(recommendation.text),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: customPreventionController,
                  decoration: const InputDecoration(
                    labelText: 'Custom preventative recommendation',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () {
                  if (customPreventionController.text.trim().isEmpty) return;
                  setState(() {
                    inspection.customPreventativeRecommendations.add(
                      customPreventionController.text.trim(),
                    );
                    customPreventionController.clear();
                  });
                  _save();
                },
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _conclusion(CylinderInspection inspection) {
    return SectionCard(
      title: 'Conclusion',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _conclusionChip(
                inspection,
                ConclusionDecision.serviceable,
                'serviceable',
              ),
              _conclusionChip(
                inspection,
                ConclusionDecision.repairable,
                'repairable',
              ),
              _conclusionChip(
                inspection,
                ConclusionDecision.beyondEconomicalRepair,
                'beyond-economical-repair',
              ),
            ],
          ),
          if (inspection.isBeyondEconomicalRepair) ...[
            const SizedBox(height: 10),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Beyond Economical Repair selected. This will be highlighted in the report summary.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _field(
            'conclusion-explanation',
            'Final explanation',
            inspection.conclusionExplanation,
            (value) => inspection.conclusionExplanation = value,
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  Widget _review(CylinderInspection inspection) {
    final result = widget.services.repository.validationService
        .validateForCompletion(inspection);
    return SectionCard(
      title: 'Review & Completion',
      trailing: StatusBadge.forInspection(inspection.status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Metric(label: 'Flagged', value: result.flaggedCount),
              _Metric(label: 'At Risk', value: result.atRiskCount),
              _Metric(
                label: 'Unsatisfactory',
                value: result.unsatisfactoryCount,
              ),
              _Metric(label: 'Critical', value: result.criticalCount),
              _Metric(label: 'Photos', value: result.photoCount),
              _Metric(label: 'Repairs', value: result.repairCount),
            ],
          ),
          const SizedBox(height: 16),
          if (result.messages.isEmpty)
            const Text('All required completion items are satisfied.')
          else
            ...result.messages.map(
              (message) => ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(message),
              ),
            ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('email-recipients-field'),
            controller: emailController,
            decoration: const InputDecoration(
              labelText: 'Email recipients (comma separated)',
              prefixIcon: Icon(Icons.alternate_email),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const ValueKey('complete-inspection-button'),
                onPressed: () async {
                  try {
                    await _save(preserveEmailedState: true);
                    final completed = await widget.services.repository
                        .markComplete(inspection.id);
                    setState(() => this.inspection = completed);
                  } catch (error) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                  }
                },
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Mark Complete'),
              ),
              if (inspection.status != InspectionStatus.draft)
                FilledButton.icon(
                  key: const ValueKey('generate-pdf-button'),
                  onPressed: () async {
                    await _save(preserveEmailedState: true);
                    final report = await widget.services.pdfService.generate(
                      inspection,
                    );
                    await widget.services.repository.recordGeneratedPdfPath(
                      inspection.id,
                      report.path,
                    );
                    inspection.generatedPdfPath = report.path;
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('PDF generated: ${report.path}')),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Generate PDF'),
                ),
              if (inspection.status != InspectionStatus.draft)
                FilledButton.icon(
                  key: const ValueKey('share-report-button'),
                  onPressed: () => _shareReport(inspection),
                  icon: const Icon(Icons.ios_share_outlined),
                  label: const Text('Share / Email PDF'),
                ),
              if (inspection.generatedPdfPath != null)
                OutlinedButton.icon(
                  onPressed: () async {
                    final path = await widget.services.exportService
                        .exportInspection(inspection);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Export created: $path')),
                    );
                  },
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Export Inspection'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Status: ${inspection.status.label}'),
        ],
      ),
    );
  }

  Widget _signatures(CylinderInspection inspection) {
    return SectionCard(
      title: 'Signatures',
      child: Column(
        children: [
          SignatureBlock(
            title: 'Technician Signature',
            type: SignatureType.technician,
            existing: inspection.signatureFor(SignatureType.technician),
            onSave: (name, title, bytes) async {
              final signature = await widget
                  .services
                  .repository
                  .signatureService
                  .saveSignatureBytes(
                    inspection: inspection,
                    type: SignatureType.technician,
                    printedName: name,
                    titlePosition: title,
                    bytes: bytes ?? _fallbackSignatureBytes,
                  );
              setState(() {
                inspection.signatures.removeWhere(
                  (item) => item.type == SignatureType.technician,
                );
                inspection.signatures.add(signature);
              });
              await _save();
            },
          ),
          const SizedBox(height: 14),
          SignatureBlock(
            title: 'Client Signature',
            type: SignatureType.client,
            existing: inspection.signatureFor(SignatureType.client),
            showTitleField: true,
            onSave: (name, title, bytes) async {
              final signature = await widget
                  .services
                  .repository
                  .signatureService
                  .saveSignatureBytes(
                    inspection: inspection,
                    type: SignatureType.client,
                    printedName: name,
                    titlePosition: title,
                    bytes: bytes ?? _fallbackSignatureBytes,
                  );
              setState(() {
                inspection.clientSignatureSkipped = false;
                inspection.clientSignatureSkipReason = '';
                inspection.signatures.removeWhere(
                  (item) => item.type == SignatureType.client,
                );
                inspection.signatures.add(signature);
              });
              await _save();
            },
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckboxListTile(
                    title: const Text('Client unavailable/refused'),
                    value: inspection.clientSignatureSkipped,
                    onChanged: (value) {
                      setState(() {
                        inspection.clientSignatureSkipped = value ?? false;
                        if (inspection.clientSignatureSkipped) {
                          inspection.signatures.removeWhere(
                            (item) => item.type == SignatureType.client,
                          );
                        }
                      });
                      _save();
                    },
                  ),
                  if (inspection.clientSignatureSkipped)
                    _field(
                      'client-skip-reason',
                      'Reason client signature was not obtained',
                      inspection.clientSignatureSkipReason,
                      (value) => inspection.clientSignatureSkipReason = value,
                      maxLines: 2,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final itemWidth = width >= 900 ? (width - 16) / 2 : width;
        return Wrap(
          spacing: 16,
          runSpacing: 14,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }

  Widget _field(
    String key,
    String label,
    String initialValue,
    ValueChanged<String> onChanged, {
    int maxLines = 1,
  }) {
    return TextFormField(
      key: ValueKey(key),
      initialValue: initialValue,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
      onChanged: (value) {
        onChanged(value);
        _save();
      },
    );
  }

  Widget _measurementChip(
    MeasurementObservation measurement,
    MeasurementResult result,
    String keyName,
  ) {
    return ChoiceChip(
      key: ValueKey('measurement-result-${measurement.itemKey}-$keyName'),
      selected: measurement.result == result,
      label: Text(result.label),
      onSelected: (_) {
        setState(() {
          measurement.result = result;
          measurement.isNA = result == MeasurementResult.notApplicable;
          measurement.isNotMeasured = result == MeasurementResult.notApplicable;
        });
        _save();
      },
    );
  }

  Widget _conclusionChip(
    CylinderInspection inspection,
    ConclusionDecision decision,
    String keyName,
  ) {
    return ChoiceChip(
      key: ValueKey('conclusion-$keyName'),
      selected: inspection.finalConclusion == decision,
      label: Text(decision.label),
      onSelected: (_) {
        setState(() => inspection.finalConclusion = decision);
        _save();
      },
    );
  }

  Future<void> _addPhoto(
    String sectionKey,
    String itemKey, {
    String caption = 'Photo evidence',
    bool fromGallery = false,
  }) async {
    final current = inspection;
    if (current == null) return;
    final photo = fromGallery
        ? await widget.services.repository.photoService.addFromGallery(
            inspection: current,
            sectionKey: sectionKey,
            itemKey: itemKey,
            caption: caption,
          )
        : await widget.services.repository.photoService.addFromCamera(
            inspection: current,
            sectionKey: sectionKey,
            itemKey: itemKey,
            caption: caption,
          );
    if (photo == null) return;
    setState(() => current.photos.add(photo));
    await _save();
  }

  Future<void> _deletePhoto(InspectionPhoto photo) async {
    final current = inspection;
    if (current == null) return;
    current.photos.removeWhere((item) => item.id == photo.id);
    final file = File(photo.filePath);
    if (await file.exists()) await file.delete();
    setState(() {});
    await _save();
  }

  Future<void> _shareReport(CylinderInspection inspection) async {
    try {
      var path = inspection.generatedPdfPath;
      if (path == null) {
        await _save(preserveEmailedState: true);
        final report = await widget.services.pdfService.generate(inspection);
        await widget.services.repository.recordGeneratedPdfPath(
          inspection.id,
          report.path,
        );
        path = report.path;
        inspection.generatedPdfPath = report.path;
        if (mounted) {
          setState(() {});
        }
      }
      final defaultSubject =
          'CTS Hydraulic Cylinder Inspection Report - ${inspection.documentNumber}';
      final defaultBody =
          'Hello,\n\nPlease find attached the CTS Hydraulic Cylinder Inspection Report with Failure Analysis.\n\nRegards,\nCTS';
      final shared = await widget.services.emailShareService.shareReport(
        inspectionId: inspection.id,
        pdfPath: path,
        recipients: emailController.text
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
        subject: defaultSubject,
        body: defaultBody,
        markEmailedAfterShare: false,
      );
      if (!mounted) return;
      if (!shared) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Share was not completed.')),
        );
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mark this inspection as emailed?'),
          content: const Text(
            'The PDF was handed off to Android sharing. Mark this inspection as emailed only after you have completed the email/share step.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Not Yet'),
            ),
            FilledButton(
              onPressed: () async {
                final emailed = await widget.services.repository.markEmailed(
                  inspection.id,
                );
                if (!context.mounted || !mounted) return;
                setState(() => this.inspection = emailed);
                Navigator.of(context).pop();
              },
              child: const Text('Mark Emailed'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to generate or share the PDF. Please try again.',
          ),
        ),
      );
    }
  }
}

extension on CylinderInspection {
  int get photoCountForList => photos.length;
}

const _fallbackSignatureBytes = <int>[
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  120,
  156,
  99,
  248,
  207,
  192,
  240,
  31,
  0,
  5,
  0,
  1,
  255,
  137,
  153,
  61,
  29,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];
