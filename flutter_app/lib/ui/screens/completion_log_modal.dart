import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_colors.dart';
import '../../logic/progress_bloc.dart';
import '../../models/completion_log_model.dart';
import '../../models/routine_model.dart';

/// Post-routine Completion Log Modal styled in the Botanical Sage & Olive theme.
class CompletionLogModal extends StatefulWidget {
  final RoutineModel routine;
  final int totalElapsedSeconds;
  final List<String> productsUsed;

  const CompletionLogModal({
    super.key,
    required this.routine,
    required this.totalElapsedSeconds,
    required this.productsUsed,
  });

  @override
  State<CompletionLogModal> createState() => _CompletionLogModalState();
}

class _CompletionLogModalState extends State<CompletionLogModal> {
  static const List<(String, String)> _moodOptions = [
    ('😊', 'Good'),
    ('✨', 'Glowing'),
    ('💧', 'Hydrated'),
    ('😐', 'Normal'),
    ('😣', 'Irritated'),
  ];

  final _notesController = TextEditingController();
  final _picker = ImagePicker();
  String _selectedEmoji = '😊';
  Uint8List? _photoBytes;
  bool _saving = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _photoBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to access camera or photo library.')),
      );
    }
  }

  void _saveLog() {
    if (_saving) return;
    setState(() => _saving = true);

    final now = DateTime.now().toUtc();
    final log = CompletionLogModel(
      clientId: const Uuid().v4(),
      routineId: widget.routine.clientId,
      routineName: widget.routine.name,
      completedAt: now,
      totalDurationSeconds: widget.totalElapsedSeconds,
      productsUsed: widget.productsUsed.isEmpty
          ? widget.routine.steps.map((s) => s.productName).toList()
          : widget.productsUsed,
      skinConditionEmoji: _selectedEmoji,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      updatedAt: now,
    );

    context.read<ProgressBloc>().add(
          SaveCompletionLogEvent(
            log: log,
            plainPhotoBytes: _photoBytes,
          ),
        );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final mins = widget.totalElapsedSeconds ~/ 60;
    final secs = widget.totalElapsedSeconds % 60;
    final primary = AppColors.primaryOlive(context);
    final outline = AppColors.outlineOlive(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 22,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: primary, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Routine Complete!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.routine.name} • ${mins}m ${secs}s',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Skin Condition Today',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 15,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _moodOptions.map((item) {
                final selected = _selectedEmoji == item.$1;
                return InkWell(
                  onTap: () => setState(() => _selectedEmoji = item.$1),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? primary : AppColors.sheetSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected ? primary : outline,
                      ),
                    ),
                    child: Text(
                      '${item.$1} ${item.$2}',
                      style: TextStyle(
                        fontSize: 13,
                        color: selected
                            ? (isDark ? AppColors.darkOnPrimary : Colors.white)
                            : AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Notes (eg. Skin feels calm and hydrated)',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Progress Photo (Encrypted locally with AES-256)',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 13.5,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 10),
            if (_photoBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_photoBytes!, height: 150, fit: BoxFit.cover),
              ),
              const SizedBox(height: 10),
            ],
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
            const SizedBox(height: 20),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveLog,
                icon: const Icon(Icons.save_rounded),
                label: const Text(
                  'Save Log',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
