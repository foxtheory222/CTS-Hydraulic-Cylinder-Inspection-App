import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import '../data/models/cylinder_inspection.dart';

class SignatureBlock extends StatefulWidget {
  const SignatureBlock({
    super.key,
    required this.title,
    required this.type,
    required this.existing,
    required this.onSave,
    this.showTitleField = false,
  });

  final String title;
  final SignatureType type;
  final SignatureRecord? existing;
  final bool showTitleField;
  final Future<void> Function(String name, String title, List<int>? bytes)
  onSave;

  @override
  State<SignatureBlock> createState() => _SignatureBlockState();
}

class _SignatureBlockState extends State<SignatureBlock> {
  late final TextEditingController nameController;
  late final TextEditingController titleController;
  late final SignatureController signatureController;
  String? errorMessage;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.existing?.printedName);
    titleController = TextEditingController(
      text: widget.existing?.titlePosition,
    );
    signatureController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    titleController.dispose();
    signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signed = widget.existing != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (signed)
                  const Chip(
                    avatar: Icon(Icons.verified_outlined, size: 16),
                    label: Text('Captured'),
                  ),
              ],
            ),
            if (signed) ...[
              const SizedBox(height: 6),
              Text(
                'Saved for ${widget.existing!.printedName}. Draw again only to replace it.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: ValueKey('signature-name-${widget.type.name}'),
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Typed name'),
            ),
            if (widget.showTitleField) ...[
              const SizedBox(height: 12),
              TextField(
                key: ValueKey('signature-title-${widget.type.name}'),
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title / Position',
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              key: ValueKey('signature-pad-${widget.type.name}'),
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Signature(
                  controller: signatureController,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                errorMessage!,
                key: ValueKey('signature-error-${widget.type.name}'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: saving ? null : signatureController.clear,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear'),
                ),
                FilledButton.icon(
                  key: ValueKey('signature-save-${widget.type.name}'),
                  onPressed: saving ? null : _save,
                  icon: saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.draw_outlined),
                  label: Text(signed ? 'Replace Signature' : 'Save Signature'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      setState(() => errorMessage = 'Enter the signer’s printed name.');
      return;
    }
    if (signatureController.isEmpty) {
      setState(
        () => errorMessage = 'Draw a signature in the box before saving.',
      );
      return;
    }

    setState(() {
      saving = true;
      errorMessage = null;
    });
    try {
      final bytes = await signatureController.toPngBytes();
      if (bytes == null || bytes.isEmpty) {
        throw StateError('The signature image could not be created.');
      }
      await widget.onSave(name, titleController.text.trim(), bytes);
      signatureController.clear();
    } catch (_) {
      if (mounted) {
        setState(() {
          errorMessage = 'The signature could not be saved. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
