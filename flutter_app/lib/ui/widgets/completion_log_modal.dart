import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../models/completion_log_model.dart';
import '../../models/routine_model.dart';
import '../../repositories/log_repository.dart';

/// FR-3.1, FR-3.2, FR-3.3 & NFR-4.1: Routine ပြီးဆုံးချိန်တွင်
/// Skin Condition Emoji ရွေးချယ်ခြင်း၊ မှတ်စုရေးခြင်းနှင့် Sandboxed Selfie ဓာတ်ပုံသိမ်းဆည်းသည့် Modal ဖြစ်သည်။
class CompletionLogModal extends StatefulWidget {
  final RoutineModel routine;
  final int totalElapsedSeconds;
  final LogRepository logRepository;

  const CompletionLogModal({
    super.key,
    required this.routine,
    required this.totalElapsedSeconds,
    required this.logRepository,
  });

  @override
  State<CompletionLogModal> createState() => _CompletionLogModalState();
}

class _CompletionLogModalState extends State<CompletionLogModal> {
  static const List<String> _skinEmojis = ['✨', '😊', '💧', '😐', '😣', '🔴'];

  String _selectedEmoji = '😊';
  final _notesController = TextEditingController();
  String? _encryptedPhotoPath;
  Uint8List? _previewBytes;
  bool _isSaving = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1200);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final relPath = await widget.logRepository.saveEncryptedProgressPhoto(picked.path);
      if (!mounted) return;
      setState(() {
        _encryptedPhotoPath = relPath;
        _previewBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $e')),
      );
    }
  }

  Future<void> _saveAndClose() async {
    setState(() => _isSaving = true);
    final now = DateTime.now().toUtc();
    final log = CompletionLogModel(
      clientId: const Uuid().v4(),
      routineId: widget.routine.clientId,
      routineName: widget.routine.name,
      completedAt: now,
      totalDurationSeconds: widget.totalElapsedSeconds,
      productsUsed: widget.routine.steps.map((s) => s.productName).toList(),
      skinConditionEmoji: _selectedEmoji,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      photoRelativePath: _encryptedPhotoPath,
      updatedAt: now,
    );
    if (mounted) {
      Navigator.of(context).pop(log);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.celebration_rounded, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Routine complete! 🎉',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.routine.name} • ${widget.totalElapsedSeconds}s elapsed',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Text(
              'Skin mood today',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _skinEmojis.map((emoji) {
                final selected = emoji == _selectedEmoji;
                return ChoiceChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 22)),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedEmoji = emoji),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (e.g. hydrated / slightly dry)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Progress photo (AES-256 Sandboxed Storage)',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            if (_previewBytes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _previewBytes!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveAndClose,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Save log'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
