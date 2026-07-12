import 'dart:async';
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
  List<CylinderInspection> allInspections = <CylinderInspection>[];
  bool loading = true;
  String? loadError;
  int reloadGeneration = 0;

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
    final generation = ++reloadGeneration;
    if (mounted) {
      setState(() {
        loading = true;
        loadError = null;
      });
    }
    try {
      await widget.services.repository.flushPendingSaves();
      final all = await widget.services.repository.listInspections();
      if (!mounted || generation != reloadGeneration) return;
      setState(() {
        allInspections = all;
        inspections = _filterInspections(all, searchController.text);
        loading = false;
      });
    } catch (_) {
      if (!mounted || generation != reloadGeneration) return;
      setState(() {
        loading = false;
        loadError = 'Saved inspections could not be loaded.';
      });
    }
  }

  List<CylinderInspection> _filterInspections(
    List<CylinderInspection> source,
    String query,
  ) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return List<CylinderInspection>.of(source);
    return source.where((inspection) {
      final searchable = [
        inspection.clientName,
        inspection.projectMachine,
        inspection.workOrderNumber,
        inspection.customerReference,
        inspection.assetEquipmentName,
        inspection.locationSite,
        inspection.technicianName,
        inspection.servicingShop,
        inspection.documentNumber,
        inspection.cylinderType,
        inspection.cylinderSerialNumber,
        inspection.status.label,
      ].join(' ').toLowerCase();
      return searchable.contains(normalized);
    }).toList();
  }

  void _applySearch(String query) {
    setState(() => inspections = _filterInspections(allInspections, query));
  }

  Future<void> _newInspection() async {
    try {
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
    } catch (_) {
      _showError('A new inspection could not be created. Please try again.');
    }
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
    try {
      await widget.services.repository.duplicateInspection(
        inspections.first.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Duplicate created')));
      await _reload();
    } catch (_) {
      _showError('The inspection could not be duplicated.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = allInspections
        .where((item) => item.status == InspectionStatus.draft)
        .length;
    final complete = allInspections
        .where((item) => item.status == InspectionStatus.complete)
        .length;
    final emailed = allInspections
        .where((item) => item.status == InspectionStatus.emailed)
        .length;
    final critical = allInspections
        .where(
          (item) => item.criticalCount > 0 || item.isBeyondEconomicalRepair,
        )
        .length;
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
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: ListView(
                key: const ValueKey('dashboard-list'),
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final search = TextField(
                        key: const ValueKey('dashboard-search'),
                        controller: searchController,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          labelText: 'Search inspections',
                          hintText: 'Client, work order, serial, technician…',
                        ),
                        onChanged: _applySearch,
                      );
                      final duplicate = OutlinedButton.icon(
                        key: const ValueKey('duplicate-first-inspection'),
                        onPressed: inspections.isEmpty ? null : _duplicateFirst,
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Duplicate top result'),
                      );
                      if (constraints.maxWidth < 720) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            search,
                            const SizedBox(height: 10),
                            duplicate,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: search),
                          const SizedBox(width: 12),
                          duplicate,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _Metric(
                        label: 'Draft',
                        value: draft,
                        icon: Icons.edit_note_outlined,
                        color: CtsPalette.slate,
                      ),
                      _Metric(
                        label: 'Complete',
                        value: complete,
                        icon: Icons.verified_outlined,
                        color: CtsPalette.success,
                      ),
                      _Metric(
                        label: 'Emailed',
                        value: emailed,
                        icon: Icons.mark_email_read_outlined,
                        color: CtsPalette.info,
                      ),
                      _Metric(
                        label: 'Critical / BER',
                        value: critical,
                        icon: Icons.warning_amber_rounded,
                        color: CtsPalette.danger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Inspection records',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        '${inspections.length} shown · ${allInspections.length} total',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 56),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (loadError != null)
                    _DashboardMessage(
                      icon: Icons.cloud_off_outlined,
                      title: loadError!,
                      action: TextButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    )
                  else if (inspections.isEmpty)
                    _DashboardMessage(
                      icon: searchController.text.trim().isEmpty
                          ? Icons.assignment_outlined
                          : Icons.search_off_outlined,
                      title: searchController.text.trim().isEmpty
                          ? 'No inspections saved yet.'
                          : 'No inspections match this search.',
                    )
                  else
                    for (
                      var index = 0;
                      index < inspections.length;
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final inspection = inspections[index];
                          return Card(
                            child: ListTile(
                              key: ValueKey(
                                'inspection-record-${inspection.id}',
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              onTap: () => _openInspection(inspection.id),
                              leading: StatusBadge.forInspection(
                                inspection.status,
                              ),
                              title: Text(
                                '${inspection.clientName.isEmpty ? 'Cylinder inspection' : inspection.clientName} · ${inspection.workOrderNumber.isEmpty ? 'No work order' : inspection.workOrderNumber}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${inspection.documentNumber} · ${inspection.cylinderSerialNumber.isEmpty ? 'No serial' : inspection.cylinderSerialNumber} · ${inspection.technicianName.isEmpty ? 'Unassigned' : inspection.technicianName}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Chip(
                                avatar: const Icon(
                                  Icons.photo_outlined,
                                  size: 16,
                                ),
                                label: Text('${inspection.photoCountForList}'),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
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
  const _Metric({
    required this.label,
    required this.value,
    this.icon,
    this.color,
  });

  final String label;
  final int value;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = color ?? scheme.primary;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 9),
            ],
            Text(
              '$value',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 7),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({
    required this.icon,
    required this.title,
    this.action,
  });

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
        child: Column(
          children: [
            Icon(
              icon,
              size: 42,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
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
  String? loadError;
  int selectedSection = 0;
  bool actionInProgress = false;
  final customRepairController = TextEditingController();
  final customPreventionController = TextEditingController();
  final emailController = TextEditingController();
  Timer? fieldSaveTimer;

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
    if (fieldSaveTimer != null) {
      fieldSaveTimer!.cancel();
      fieldSaveTimer = null;
      _save();
    }
    customRepairController.dispose();
    customPreventionController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final loaded = await widget.services.repository.getInspection(
        widget.inspectionId,
      );
      if (!mounted) return;
      setState(() {
        inspection = loaded;
        loadError = loaded == null
            ? 'This inspection could not be found.'
            : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => loadError = 'This inspection could not be loaded.');
      }
    }
  }

  Future<bool> _save({bool preserveEmailedState = false}) async {
    final current = inspection;
    if (current == null) return false;
    final includesPendingFieldEdit = fieldSaveTimer?.isActive ?? false;
    fieldSaveTimer?.cancel();
    fieldSaveTimer = null;
    final previousStatus = current.status;
    try {
      await widget.services.repository.saveInspection(
        current,
        preserveEmailedState: preserveEmailedState && !includesPendingFieldEdit,
      );
      if (mounted && previousStatus != current.status) setState(() {});
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Changes could not be saved. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }
  }

  void _setSection(int index) {
    setState(() => selectedSection = index);
  }

  @override
  Widget build(BuildContext context) {
    final current = inspection;
    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hydraulic cylinder inspection')),
        body: Center(
          child: loadError == null
              ? const CircularProgressIndicator()
              : _DashboardMessage(
                  icon: Icons.error_outline,
                  title: loadError!,
                  action: FilledButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to inspections'),
                  ),
                ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${current.documentNumber} · Status: ${current.status.label}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(child: StatusBadge.forInspection(current.status)),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final sectionBody = Expanded(
            child: ListView(
              key: ValueKey('section-body-$selectedSection'),
              padding: EdgeInsets.all(compact ? 12 : 18),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: _sectionBody(current),
                  ),
                ),
              ],
            ),
          );
          if (compact) {
            return Column(
              children: [
                _sectionNavigation(axis: Axis.horizontal),
                const Divider(height: 1),
                sectionBody,
              ],
            );
          }
          return Row(
            children: [
              SizedBox(
                width: 224,
                child: _sectionNavigation(axis: Axis.vertical),
              ),
              const VerticalDivider(width: 1),
              sectionBody,
            ],
          );
        },
      ),
    );
  }

  Widget _sectionNavigation({required Axis axis}) {
    final horizontal = axis == Axis.horizontal;
    return SizedBox(
      height: horizontal ? 68 : null,
      child: ListView.separated(
        key: const ValueKey('section-nav-list'),
        scrollDirection: axis,
        padding: const EdgeInsets.all(10),
        itemCount: sections.length,
        separatorBuilder: (context, index) =>
            SizedBox(width: horizontal ? 8 : 0, height: horizontal ? 0 : 7),
        itemBuilder: (context, index) {
          final section = sections[index];
          final selected = index == selectedSection;
          return SizedBox(
            width: horizontal ? 154 : null,
            child: FilledButton.tonalIcon(
              key: ValueKey('nav-${section.$3}'),
              style: FilledButton.styleFrom(
                alignment: Alignment.centerLeft,
                backgroundColor: selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                foregroundColor: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              onPressed: () => _setSection(index),
              icon: Icon(section.$2, size: 20),
              label: Text(
                '${index + 1}. ${section.$1}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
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
                        final newlyCritical =
                            finding.conditionRating !=
                                ConditionRating.critical &&
                            rating == ConditionRating.critical;
                        setState(() {
                          finding.conditionRating = rating;
                          if (newlyCritical || inspection.criticalCount == 0) {
                            inspection.criticalAcknowledged = false;
                          }
                        });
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
            _criticalAcknowledgement(inspection),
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
          if (inspection.criticalCount > 0)
            _criticalAcknowledgement(inspection),
        ],
      ),
    );
  }

  Widget _criticalAcknowledgement(CylinderInspection inspection) {
    return Card(
      child: CheckboxListTile(
        key: const ValueKey('critical-acknowledged'),
        value: inspection.criticalAcknowledged,
        onChanged: (value) {
          setState(() => inspection.criticalAcknowledged = value ?? false);
          _save();
        },
        secondary: const Icon(
          Icons.warning_amber_rounded,
          color: CtsPalette.danger,
        ),
        title: const Text(
          criticalWarningText,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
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
          _field(
            'failure-customCause',
            'Custom possible cause',
            failure.customCauses.join(', '),
            (value) {
              failure.customCauses
                ..clear()
                ..addAll(
                  value
                      .split(',')
                      .map((cause) => cause.trim())
                      .where((cause) => cause.isNotEmpty),
                );
            },
          ),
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
                onPressed: actionInProgress
                    ? null
                    : () async {
                        setState(() => actionInProgress = true);
                        try {
                          if (!await _save(preserveEmailedState: true)) return;
                          final completed = await widget.services.repository
                              .markComplete(inspection.id);
                          if (!mounted) return;
                          setState(() => this.inspection = completed);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Inspection marked Complete.'),
                            ),
                          );
                        } catch (error) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error.toString().replaceFirst(
                                  'Bad state: ',
                                  '',
                                ),
                              ),
                            ),
                          );
                        } finally {
                          if (mounted) setState(() => actionInProgress = false);
                        }
                      },
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Mark Complete'),
              ),
              if (inspection.status != InspectionStatus.draft)
                FilledButton.icon(
                  key: const ValueKey('generate-pdf-button'),
                  onPressed: actionInProgress
                      ? null
                      : () => _generatePdf(inspection),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Generate PDF'),
                ),
              if (inspection.status != InspectionStatus.draft)
                FilledButton.icon(
                  key: const ValueKey('share-report-button'),
                  onPressed: actionInProgress
                      ? null
                      : () => _shareReport(inspection),
                  icon: const Icon(Icons.ios_share_outlined),
                  label: const Text('Share / Email PDF'),
                ),
              if (inspection.generatedPdfPath != null)
                OutlinedButton.icon(
                  onPressed: actionInProgress
                      ? null
                      : () => _exportInspection(inspection),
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
              if (bytes == null || bytes.isEmpty) {
                throw StateError('A drawn signature is required.');
              }
              final previous = inspection.signatureFor(
                SignatureType.technician,
              );
              final signature = await widget
                  .services
                  .repository
                  .signatureService
                  .saveSignatureBytes(
                    inspection: inspection,
                    type: SignatureType.technician,
                    printedName: name,
                    titlePosition: title,
                    bytes: bytes,
                  );
              setState(() {
                inspection.signatures.removeWhere(
                  (item) => item.type == SignatureType.technician,
                );
                inspection.signatures.add(signature);
              });
              final saved = await _save();
              if (!saved) {
                setState(() {
                  inspection.signatures.removeWhere(
                    (item) => item.id == signature.id,
                  );
                  if (previous != null) inspection.signatures.add(previous);
                });
                await _deleteFileIfPresent(signature.signatureFilePath);
                throw StateError('The signature was not saved.');
              }
              if (previous != null) {
                await _deleteFileIfPresent(previous.signatureFilePath);
              }
            },
          ),
          const SizedBox(height: 14),
          SignatureBlock(
            title: 'Client Signature',
            type: SignatureType.client,
            existing: inspection.signatureFor(SignatureType.client),
            showTitleField: true,
            onSave: (name, title, bytes) async {
              if (bytes == null || bytes.isEmpty) {
                throw StateError('A drawn signature is required.');
              }
              final previous = inspection.signatureFor(SignatureType.client);
              final previousSkipped = inspection.clientSignatureSkipped;
              final previousSkipReason = inspection.clientSignatureSkipReason;
              final signature = await widget
                  .services
                  .repository
                  .signatureService
                  .saveSignatureBytes(
                    inspection: inspection,
                    type: SignatureType.client,
                    printedName: name,
                    titlePosition: title,
                    bytes: bytes,
                  );
              setState(() {
                inspection.clientSignatureSkipped = false;
                inspection.clientSignatureSkipReason = '';
                inspection.signatures.removeWhere(
                  (item) => item.type == SignatureType.client,
                );
                inspection.signatures.add(signature);
              });
              final saved = await _save();
              if (!saved) {
                setState(() {
                  inspection.clientSignatureSkipped = previousSkipped;
                  inspection.clientSignatureSkipReason = previousSkipReason;
                  inspection.signatures.removeWhere(
                    (item) => item.id == signature.id,
                  );
                  if (previous != null) inspection.signatures.add(previous);
                });
                await _deleteFileIfPresent(signature.signatureFilePath);
                throw StateError('The signature was not saved.');
              }
              if (previous != null) {
                await _deleteFileIfPresent(previous.signatureFilePath);
              }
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
                    onChanged: (value) async {
                      final previousSkipped = inspection.clientSignatureSkipped;
                      final previousSkipReason =
                          inspection.clientSignatureSkipReason;
                      final previous = inspection.signatureFor(
                        SignatureType.client,
                      );
                      setState(() {
                        inspection.clientSignatureSkipped = value ?? false;
                        if (inspection.clientSignatureSkipped) {
                          inspection.signatures.removeWhere(
                            (item) => item.type == SignatureType.client,
                          );
                        }
                      });
                      final saved = await _save();
                      if (!saved) {
                        setState(() {
                          inspection.clientSignatureSkipped = previousSkipped;
                          inspection.clientSignatureSkipReason =
                              previousSkipReason;
                          if (previous != null &&
                              inspection.signatureFor(SignatureType.client) ==
                                  null) {
                            inspection.signatures.add(previous);
                          }
                        });
                        return;
                      }
                      if (inspection.clientSignatureSkipped &&
                          previous != null) {
                        await _deleteFileIfPresent(previous.signatureFilePath);
                      }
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
        fieldSaveTimer?.cancel();
        fieldSaveTimer = Timer(const Duration(milliseconds: 300), () {
          fieldSaveTimer = null;
          _save();
        });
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
      selected:
          measurement.result == result &&
          (result != MeasurementResult.notApplicable ||
              measurement.isNA ||
              measurement.isNotMeasured),
      label: Text(result.label),
      onSelected: (_) {
        final newlyCritical =
            measurement.result != MeasurementResult.critical &&
            result == MeasurementResult.critical;
        setState(() {
          measurement.result = result;
          measurement.isNA = result == MeasurementResult.notApplicable;
          measurement.isNotMeasured = result == MeasurementResult.notApplicable;
          final current = inspection;
          if (current != null &&
              (newlyCritical || current.criticalCount == 0)) {
            current.criticalAcknowledged = false;
          }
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
    try {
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
      if (photo == null || !mounted) return;
      setState(() => current.photos.add(photo));
      if (!await _save()) {
        if (mounted) {
          setState(
            () => current.photos.removeWhere((item) => item.id == photo.id),
          );
        }
        await _deleteFileIfPresent(photo.filePath);
      }
    } catch (_) {
      _showFormError(
        fromGallery
            ? 'The photo could not be added from the gallery.'
            : 'The camera could not add a photo. Check that a camera app is available and try again.',
      );
    }
  }

  Future<void> _deletePhoto(InspectionPhoto photo) async {
    final current = inspection;
    if (current == null) return;
    try {
      final index = current.photos.indexWhere((item) => item.id == photo.id);
      if (index < 0) return;
      current.photos.removeAt(index);
      setState(() {});
      if (!await _save()) {
        if (mounted) setState(() => current.photos.insert(index, photo));
        return;
      }
      await _deleteFileIfPresent(photo.filePath);
    } catch (_) {
      _showFormError('The photo could not be deleted.');
    }
  }

  Future<void> _deleteFileIfPresent(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The record already points at the replacement; an orphaned old image is
      // preferable to losing the newly saved signature.
    }
  }

  Future<void> _generatePdf(CylinderInspection inspection) async {
    if (actionInProgress) return;
    setState(() => actionInProgress = true);
    try {
      if (!await _prepareApprovedAction()) return;
      final report = await widget.services.pdfService.generate(inspection);
      await widget.services.repository.recordGeneratedPdfPath(
        inspection.id,
        report.path,
      );
      inspection.generatedPdfPath = report.path;
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PDF report generated and saved.')),
      );
    } catch (_) {
      _showFormError('The PDF could not be generated. Please try again.');
    } finally {
      if (mounted) setState(() => actionInProgress = false);
    }
  }

  Future<void> _exportInspection(CylinderInspection inspection) async {
    if (actionInProgress) return;
    setState(() => actionInProgress = true);
    try {
      if (!await _prepareApprovedAction()) return;
      final path = await widget.services.exportService.exportInspection(
        inspection,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export created: $path')));
    } catch (_) {
      _showFormError('The inspection export could not be created.');
    } finally {
      if (mounted) setState(() => actionInProgress = false);
    }
  }

  void _showFormError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<bool> _prepareApprovedAction() async {
    // Wait behind any field autosaves before using an approved report. A rapid
    // edit followed by Generate/Share must not leak the now-stale PDF.
    if (!await _save(preserveEmailedState: true)) return false;
    if (inspection?.status == InspectionStatus.draft) {
      _showFormError(
        'This inspection changed. Mark it Complete again before generating, exporting, or sharing a report.',
      );
      return false;
    }
    return true;
  }

  Future<void> _shareReport(CylinderInspection inspection) async {
    if (actionInProgress) return;
    final recipients = emailController.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (recipients.any((email) => !emailPattern.hasMatch(email))) {
      _showFormError('Check the recipient email addresses and try again.');
      return;
    }
    // The recipient field can retain focus after Android's share handoff.
    // Explicitly release it so the keyboard cannot cover the confirmation
    // controls when the app resumes on a compact device.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => actionInProgress = true);
    try {
      if (!await _prepareApprovedAction()) return;
      var path = inspection.generatedPdfPath;
      final existingPdf = path == null ? null : File(path);
      if (existingPdf == null ||
          !await existingPdf.exists() ||
          await existingPdf.length() == 0) {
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
        pdfPath: path!,
        recipients: recipients,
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
      var markingEmailed = false;
      String? markEmailedError;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Mark this inspection as emailed?'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The PDF is ready to share. Mark this inspection as emailed only after you have completed the email/share step.',
                  ),
                  if (markEmailedError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      markEmailedError!,
                      style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: markingEmailed
                              ? null
                              : () => Navigator.of(dialogContext).pop(),
                          child: const Text('Not Yet'),
                        ),
                        FilledButton(
                          key: const ValueKey('mark-emailed-button'),
                          onPressed: markingEmailed
                              ? null
                              : () async {
                                  setDialogState(() {
                                    markingEmailed = true;
                                    markEmailedError = null;
                                  });
                                  try {
                                    final emailed = await widget
                                        .services
                                        .repository
                                        .markEmailed(inspection.id);
                                    if (!dialogContext.mounted || !mounted) {
                                      return;
                                    }
                                    setState(() => this.inspection = emailed);
                                    Navigator.of(dialogContext).pop();
                                  } catch (_) {
                                    if (!dialogContext.mounted) return;
                                    setDialogState(() {
                                      markingEmailed = false;
                                      markEmailedError =
                                          'The emailed status could not be saved. Please try again.';
                                    });
                                  }
                                },
                          child: markingEmailed
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Mark Emailed'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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
    } finally {
      if (mounted) setState(() => actionInProgress = false);
    }
  }
}

extension on CylinderInspection {
  int get photoCountForList => photos.length;
}
