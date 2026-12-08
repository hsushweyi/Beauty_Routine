import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:uuid/uuid.dart';

import '../../constants/app_colors.dart';
import '../../constants/ingredient_rules.dart';
import '../../logic/log_bloc.dart';
import '../../logic/shelf_bloc.dart';
import '../../models/product_model.dart';
import '../../models/routine_model.dart';
import '../../repositories/log_repository.dart';
import '../../services/export_service.dart';
import '../widgets/before_after_compare.dart';

/// UI/UX Screen 5: Progress & Inventory Tab
/// ၁) Calendar, Streak, Before/After ဓာတ်ပုံ နှိုင်းယှဉ်မှု နှင့် CSV/PDF Export (FR-3.1, FR-3.2, NFR-5.2)
/// ၂) Product Shelf နှင့် PAO Expiry Tracker (FR-4.1, FR-4.2)
class ProgressShelfScreen extends StatefulWidget {
  const ProgressShelfScreen({super.key});

  @override
  State<ProgressShelfScreen> createState() => _ProgressShelfScreenState();
}

class _ProgressShelfScreenState extends State<ProgressShelfScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  Future<void> _handleExport(BuildContext context, {required bool isPdf}) async {
    final logs = context.read<LogBloc>().state.logs;
    final products = context.read<ShelfBloc>().state.products;
    final exportService = context.read<ExportService>();

    try {
      final file = isPdf
          ? await exportService.exportToPdf(logs: logs, products: products)
          : await exportService.exportToCsv(logs: logs, products: products);
      await exportService.shareFile(
        file,
        subject: 'Skincare Routine & Progress Report (${isPdf ? "PDF" : "CSV"})',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ဖိုင်ထုတ်ယူပြီးပါပြီ: ${file.path}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export မအောင်မြင်ပါ: $e')),
      );
    }
  }

  Future<void> _openProductDialog(BuildContext context, {ProductModel? existing}) async {
    final result = await showDialog<ProductModel>(
      context: context,
      builder: (_) => _ProductEditorDialog(existing: existing),
    );
    if (result != null && context.mounted) {
      context.read<ShelfBloc>().add(SaveProductEvent(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('တိုးတက်မှု & ပစ္စည်းစာရင်း'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.calendar_month), text: 'ပြက္ခဒိန် & ဓာတ်ပုံ'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Product Shelf'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildProgressTab(context),
            _buildShelfTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressTab(BuildContext context) {
    return BlocBuilder<LogBloc, LogState>(
      builder: (context, logState) {
        final stats = logState.streakStats;
        final logsForSelected = _selectedDay == null
            ? logState.logs.take(10).toList()
            : logState.logs.where((l) {
                final d = l.completedAt.toLocal();
                return d.year == _selectedDay!.year &&
                    d.month == _selectedDay!.month &&
                    d.day == _selectedDay!.day;
              }).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // NFR-5.2: CSV / PDF Export ခလုတ်များ
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleExport(context, isPdf: false),
                    icon: const Icon(Icons.table_chart_outlined),
                    label: const Text('CSV ထုတ်မည်'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleExport(context, isPdf: true),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF ထုတ်မည်'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2035, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                eventLoader: (day) {
                  final key = DateTime(day.year, day.month, day.day);
                  return stats.completedDayKeys.contains(key) ? [true] : [];
                },
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
              ),
            ),
            const SizedBox(height: 14),
            BeforeAfterCompareWidget(
              photoLogs: logState.logsWithPhotos,
              logRepository: context.read<LogRepository>(),
            ),
            const SizedBox(height: 16),
            Text(
              'Routine ပြီးမြောက်မှု မှတ်တမ်းများ',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (logsForSelected.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('ရွေးချယ်ထားသော ရက်အတွက် မှတ်တမ်းမရှိပါ။'),
                ),
              )
            else
              ...logsForSelected.map(
                (l) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Text(l.skinConditionEmoji, style: const TextStyle(fontSize: 26)),
                    title: Text(l.routineName),
                    subtitle: Text(
                      '${DateFormat('yyyy-MM-dd HH:mm').format(l.completedAt.toLocal())} • ${l.totalDurationSeconds}s'
                      '${l.notes != null ? "\n${l.notes}" : ""}',
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildShelfTab(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocBuilder<ShelfBloc, ShelfState>(
      builder: (context, shelfState) {
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'shelf_add_product',
            onPressed: () => _openProductDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('ပစ္စည်းအသစ်'),
          ),
          body: shelfState.products.isEmpty
              ? const Center(child: Text('Product Shelf ထဲတွင် ပစ္စည်းမရှိသေးပါ။'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: shelfState.products.length,
                  itemBuilder: (context, index) {
                    final p = shelfState.products[index];
                    final status = p.expiryStatus();
                    final daysLeft = p.daysRemaining();

                    final Color statusColor;
                    if (status == ExpiryStatus.expired) {
                      statusColor = isDark ? AppColors.statusDangerDark : AppColors.statusDanger;
                    } else if (status == ExpiryStatus.expiringSoon) {
                      statusColor = isDark ? AppColors.statusWarningDark : AppColors.statusWarning;
                    } else {
                      statusColor = isDark ? AppColors.statusActiveDark : AppColors.statusActive;
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text('${p.brand} — ${p.name}'),
                        subtitle: Text(
                          '${p.category.apiValue} • PAO ${p.paoMonths}M'
                          '${daysLeft != null ? " • ${daysLeft >= 0 ? "ကျန် $daysLeft ရက်" : "သက်တမ်းလွန် ${daysLeft.abs()} ရက်"}" : ""}'
                          '${p.activeIngredients.isEmpty ? "" : "\nActives: ${p.activeIngredients.join(", ")}"}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: statusColor),
                              ),
                              child: Text(
                                status.labelMy,
                                style: TextStyle(fontSize: 11, color: statusColor, fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _openProductDialog(context, existing: p),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _ProductEditorDialog extends StatefulWidget {
  final ProductModel? existing;
  const _ProductEditorDialog({this.existing});

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  final _brandCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  late ProductCategory _category;
  late int _paoMonths;
  DateTime? _openedDate;
  late Set<String> _actives;

  @override
  void initState() {
    super.initState();
    _brandCtrl.text = widget.existing?.brand ?? '';
    _nameCtrl.text = widget.existing?.name ?? '';
    _category = widget.existing?.category ?? ProductCategory.serum;
    _paoMonths = widget.existing?.paoMonths ?? 12;
    _openedDate = widget.existing?.openedDate ?? DateTime.now();
    _actives = {...(widget.existing?.activeIngredients ?? [])};
  }

  @override
  void dispose() {
    _brandCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'ပစ္စည်းအသစ် ထည့်ရန်' : 'ပစ္စည်း ပြင်ဆင်ရန်'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _brandCtrl,
              decoration: const InputDecoration(labelText: 'အမှတ်တံဆိပ် (Brand)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'ပစ္စည်းအမည်', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<ProductCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'အမျိုးအစား', border: OutlineInputBorder()),
              items: ProductCategory.values
                  .map((c) => DropdownMenuItem(value: c, child: Text('${c.apiValue} (${c.labelMy})')))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _paoMonths,
              decoration: const InputDecoration(labelText: 'PAO သက်တမ်း (ဖွင့်ပြီးနောက်)', border: OutlineInputBorder()),
              items: const [3, 6, 9, 12, 18, 24]
                  .map((m) => DropdownMenuItem(value: m, child: Text('${m}M ($m လ)')))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _paoMonths = v);
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('စတင်ဖွင့်ဖောက်သည့်ရက်စွဲ'),
              subtitle: Text(
                _openedDate == null ? 'မရွေးချယ်ရသေး' : DateFormat('yyyy-MM-dd').format(_openedDate!),
              ),
              trailing: const Icon(Icons.date_range),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _openedDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2035),
                );
                if (picked != null) setState(() => _openedDate = picked);
              },
            ),
            const SizedBox(height: 6),
            const Text('Active Ingredients:'),
            Wrap(
              spacing: 6,
              children: IngredientRules.commonActives.map((ing) {
                return FilterChip(
                  label: Text(ing, style: const TextStyle(fontSize: 12)),
                  selected: _actives.contains(ing),
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _actives.add(ing);
                      } else {
                        _actives.remove(ing);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(
            onPressed: () {
              context.read<ShelfBloc>().add(DeleteProductEvent(widget.existing!.clientId));
              Navigator.of(context).pop();
            },
            child: const Text('ဖျက်မည်'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('မလုပ်တော့ပါ'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_brandCtrl.text.trim().isEmpty || _nameCtrl.text.trim().isEmpty) return;
            final now = DateTime.now().toUtc();
            Navigator.of(context).pop(
              ProductModel(
                clientId: widget.existing?.clientId ?? const Uuid().v4(),
                brand: _brandCtrl.text.trim(),
                name: _nameCtrl.text.trim(),
                category: _category,
                activeIngredients: _actives.toList(),
                openedDate: _openedDate?.toUtc(),
                paoMonths: _paoMonths,
                createdAt: widget.existing?.createdAt ?? now,
                updatedAt: now,
              ),
            );
          },
          child: const Text('သိမ်းမည်'),
        ),
      ],
    );
  }
}
