import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../constants/app_colors.dart';
import '../../constants/ingredient_rules.dart';
import '../../logic/routine_bloc.dart';
import '../../models/routine_model.dart';
import '../../services/ingredient_conflict_service.dart';
import '../widgets/botanical_widgets.dart';
import '../widgets/conflict_banner.dart';

/// Routine Builder / Editor matching the Figma "Edit Routine" and
/// "Edit Step" screens. Supports drag-to-reorder, reminders, auto-advance,
/// and live active-ingredient conflict checks.
class RoutineBuilderScreen extends StatefulWidget {
  final RoutineModel? existingRoutine;

  const RoutineBuilderScreen({super.key, this.existingRoutine});

  @override
  State<RoutineBuilderScreen> createState() => _RoutineBuilderScreenState();
}

class _RoutineBuilderScreenState extends State<RoutineBuilderScreen> {
  final _nameController = TextEditingController();
  final _conflictService = const IngredientConflictService();

  late RoutineType _routineType;
  late bool _autoAdvance;
  late List<RoutineStepModel> _steps;
  String? _reminderTime;

  bool get _isEditing => widget.existingRoutine != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRoutine;
    _nameController.text = existing?.name ?? '';
    _routineType = existing?.routineType ?? RoutineType.morning;
    _autoAdvance = existing?.autoAdvance ?? true;
    _reminderTime = existing?.reminderTime;
    _steps = List<RoutineStepModel>.from(existing?.steps ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveRoutine() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a routine name.')),
      );
      return;
    }
    if (_steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one step.')),
      );
      return;
    }

    final now = DateTime.now().toUtc();
    final reindexed = List.generate(
      _steps.length,
      (i) => _steps[i].copyWith(orderIndex: i),
    );
    final routine = RoutineModel(
      clientId: widget.existingRoutine?.clientId ?? const Uuid().v4(),
      name: name,
      routineType: _routineType,
      steps: reindexed,
      autoAdvance: _autoAdvance,
      reminderTime: _reminderTime,
      isTemplate: false,
      createdAt: widget.existingRoutine?.createdAt ?? now,
      updatedAt: now,
    );
    context.read<RoutineBloc>().add(SaveRoutineEvent(routine));
    Navigator.of(context).pop();
  }

  Future<void> _pickReminderTime() async {
    final parts = (_reminderTime ?? '21:30').split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 21,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 30) : 30,
    );
    final chosen = await showTimePicker(context: context, initialTime: initial);
    if (chosen == null) return;
    setState(() {
      _reminderTime =
          '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _openStepEditor({RoutineStepModel? step, int? index}) async {
    final result = await showModalBottomSheet<RoutineStepModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _StepEditorSheet(existing: step),
    );
    if (result == null) return;
    setState(() {
      if (index != null) {
        _steps[index] = result;
      } else {
        _steps.add(result);
      }
    });
  }

  Future<void> _deleteStep(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.sheetSurface(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Delete this step?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(ctx),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.deleteYellow,
                          foregroundColor: AppColors.lightTextPrimary,
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _steps.removeAt(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final alerts = _conflictService.evaluateRoutine(_steps);
    final primary = AppColors.primaryOlive(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, size: 26),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 4,
        title: Text(
          _isEditing ? 'Edit Routine' : 'New Routine',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton.icon(
            onPressed: _saveRoutine,
            icon: const Icon(Icons.check_box_outlined, size: 20),
            label: const Text('Save'),
            style: TextButton.styleFrom(
              foregroundColor:
                  isDark ? AppColors.darkTextSecondary : AppColors.lightSecondary,
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          _fieldLabel(context, 'Routine Name'),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'eg. Night Basic Routine',
            ),
          ),
          const SizedBox(height: 14),
          _fieldLabel(context, 'Routine Type'),
          const SizedBox(height: 6),
          DropdownButtonFormField<RoutineType>(
            initialValue: _routineType,
            isExpanded: true,
            hint: const Text('eg. Night'),
            icon: Icon(Icons.arrow_drop_down,
                color: AppColors.outlineOlive(context)),
            items: RoutineType.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(_typeLabel(t)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _routineType = v);
            },
          ),
          const SizedBox(height: 16),

          // Auto-Advance card
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            decoration: BoxDecoration(
              color: AppColors.sageCard(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Auto-Advance',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'When off, click the button to go to the next step',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.92,
                  child: Switch(
                    value: _autoAdvance,
                    onChanged: (v) => setState(() => _autoAdvance = v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Daily reminder row
          Row(
            children: [
              Icon(Icons.alarm, size: 23, color: AppColors.outlineOlive(context)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Daily Reminder : ${_reminderTime ?? 'Not set'}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              if (_reminderTime != null)
                IconButton(
                  tooltip: 'Clear reminder',
                  onPressed: () => setState(() => _reminderTime = null),
                  icon: Icon(
                    Icons.close,
                    size: 19,
                    color: AppColors.textSecondary(context),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              TextButton(
                onPressed: _pickReminderTime,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary(context),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 44),
                ),
                child: const Text(
                  'Pick Time',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          Divider(
            height: 20,
            color: AppColors.outlineOlive(context).withValues(alpha: 0.4),
          ),
          const SizedBox(height: 4),

          if (alerts.isNotEmpty) ...[
            ConflictBanner(alerts: alerts),
            const SizedBox(height: 6),
          ],

          Row(
            children: [
              Expanded(
                child: Text(
                  'Steps (${_steps.length}) — Drag to reorder',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 42,
                child: ElevatedButton(
                  onPressed: () => _openStepEditor(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: const Text(
                    '+ Add Step',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_steps.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              decoration: BoxDecoration(
                color: AppColors.sageCard(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'No steps yet. Tap + Add Step to build this routine.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: AppColors.textSecondary(context),
                ),
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _steps.length,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final moved = _steps.removeAt(oldIndex);
                  _steps.insert(newIndex, moved);
                });
              },
              itemBuilder: (context, index) {
                final step = _steps[index];
                return _buildStepCard(context, step, index);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildStepCard(
      BuildContext context, RoutineStepModel step, int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ingredients = step.activeIngredients.isEmpty
        ? ''
        : ' • ${step.activeIngredients.join(', ')}';
    final meta =
        '${step.category.apiValue} • ${step.clampedDurationSeconds}s$ingredients';

    return Container(
      key: ValueKey(step.id),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 13, 2, 13),
      decoration: BoxDecoration(
        color: AppColors.sageCard(context),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.12),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          BotanicalStepBadge(number: index + 1),
          const SizedBox(width: 14),
          Expanded(
            child: InkWell(
              onTap: () => _openStepEditor(step: step, index: index),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _stepAction(
            context,
            icon: Icons.edit_outlined,
            tooltip: 'Edit step',
            onPressed: () => _openStepEditor(step: step, index: index),
          ),
          _stepAction(
            context,
            icon: Icons.delete_outline,
            tooltip: 'Delete step',
            onPressed: () => _deleteStep(index),
          ),
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(
                Icons.drag_handle,
                size: 22,
                color: AppColors.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepAction(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      color: AppColors.textSecondary(context),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      padding: EdgeInsets.zero,
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary(context),
      ),
    );
  }

  static String _typeLabel(RoutineType type) {
    final value = type.apiValue;
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

/// Bottom sheet used to create or edit a routine step (Figma "Edit Step").
class _StepEditorSheet extends StatefulWidget {
  final RoutineStepModel? existing;

  const _StepEditorSheet({this.existing});

  @override
  State<_StepEditorSheet> createState() => _StepEditorSheetState();
}

class _StepEditorSheetState extends State<_StepEditorSheet> {
  static const _quickDurations = [15, 30, 60, 120, 300, 600];
  static const _quickLabels = ['15s', '30s', '1m', '2m', '5m', '10m'];

  final _productCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _otherIngredientCtrl = TextEditingController();

  late ProductCategory _category;
  late int _durationSeconds;
  late Set<String> _selectedIngredients;
  late List<String> _availableIngredients;

  @override
  void initState() {
    super.initState();
    _productCtrl.text = widget.existing?.productName ?? '';
    _instructionsCtrl.text = widget.existing?.instructions ?? '';
    _category = widget.existing?.category ?? ProductCategory.cleanser;
    _durationSeconds = widget.existing?.clampedDurationSeconds ?? 60;
    _selectedIngredients = {...(widget.existing?.activeIngredients ?? [])};
    _availableIngredients = [
      ...IngredientRules.commonActives,
      ..._selectedIngredients.where(
        (i) => !IngredientRules.commonActives.contains(i),
      ),
    ];
  }

  @override
  void dispose() {
    _productCtrl.dispose();
    _instructionsCtrl.dispose();
    _otherIngredientCtrl.dispose();
    super.dispose();
  }

  void _addOtherIngredient() {
    final value = _otherIngredientCtrl.text.trim();
    if (value.isEmpty) return;
    setState(() {
      if (!_availableIngredients.contains(value)) {
        _availableIngredients.add(value);
      }
      _selectedIngredients.add(value);
      _otherIngredientCtrl.clear();
    });
  }

  void _save() {
    if (_productCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a product name.')),
      );
      return;
    }
    Navigator.of(context).pop(
      RoutineStepModel(
        id: widget.existing?.id ?? const Uuid().v4(),
        orderIndex: widget.existing?.orderIndex ?? 0,
        productName: _productCtrl.text.trim(),
        category: _category,
        instructions: _instructionsCtrl.text.trim(),
        durationSeconds: _durationSeconds.clamp(10, 1800),
        activeIngredients: _selectedIngredients.toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOlive(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedText = isDark ? AppColors.darkOnPrimary : Colors.white;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Add Step' : 'Edit Step',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 20),
            _label(context, 'Product Name'),
            const SizedBox(height: 6),
            TextField(
              controller: _productCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'eg. Niacinamide Calming Gel',
              ),
            ),
            const SizedBox(height: 14),
            _label(context, 'Product Type'),
            const SizedBox(height: 6),
            DropdownButtonFormField<ProductCategory>(
              initialValue: _category,
              isExpanded: true,
              icon: Icon(Icons.arrow_drop_down,
                  color: AppColors.outlineOlive(context)),
              items: ProductCategory.values
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c.apiValue),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 14),
            _label(context, 'Usage Instructions'),
            const SizedBox(height: 6),
            TextField(
              controller: _instructionsCtrl,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Gently pat 2-3 drops all over the face until absorbed',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _label(context, 'Duration'),
                const Spacer(),
                Text(
                  _formatDuration(_durationSeconds),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
            Slider(
              value: _durationSeconds.toDouble(),
              min: 10,
              max: 1800,
              divisions: 179,
              label: _formatDuration(_durationSeconds),
              onChanged: (v) => setState(
                () => _durationSeconds = ((v ~/ 10) * 10).clamp(10, 1800),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_quickDurations.length, (i) {
                final seconds = _quickDurations[i];
                final selected = _durationSeconds == seconds;
                return _ChoiceBox(
                  label: _quickLabels[i],
                  selected: selected,
                  primary: primary,
                  selectedText: selectedText,
                  onTap: () => setState(() => _durationSeconds = seconds),
                );
              }),
            ),
            const SizedBox(height: 18),
            _label(context, 'Active Ingredients (for conflict check)'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableIngredients.map((ing) {
                final selected = _selectedIngredients.contains(ing);
                return _ChoiceBox(
                  label: ing,
                  selected: selected,
                  primary: primary,
                  selectedText: selectedText,
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _selectedIngredients.remove(ing);
                      } else {
                        _selectedIngredients.add(ing);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _otherIngredientCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Add other ingredient',
                    ),
                    onSubmitted: (_) => _addOtherIngredient(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _addOtherIngredient,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Save Step',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary(context),
      ),
    );
  }

  static String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    if (remaining == 0) return '${minutes}m';
    return '${minutes}m ${remaining}s';
  }
}

class _ChoiceBox extends StatelessWidget {
  final String label;
  final bool selected;
  final Color primary;
  final Color selectedText;
  final VoidCallback onTap;

  const _ChoiceBox({
    required this.label,
    required this.selected,
    required this.primary,
    required this.selectedText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final outline = AppColors.outlineOlive(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? primary : AppColors.sheetSurface(context),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selected ? primary : outline, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: selected ? selectedText : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }
}
