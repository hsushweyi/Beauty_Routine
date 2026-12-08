import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_colors.dart';
import '../../constants/ingredient_rules.dart';
import '../../logic/progress_bloc.dart';
import '../../logic/routine_bloc.dart';
import '../../logic/shelf_bloc.dart';
import '../../models/completion_log_model.dart';
import '../../models/product_model.dart';
import '../../models/routine_model.dart';
import '../../repositories/log_repository.dart';
import '../widgets/before_after_slider.dart';

/// Progress Screen matching Figma 6:
/// Streak stat cards, grid calendar, selected date logs, Before/After photo comparison,
/// and CSV/PDF Export buttons.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  String? _beforeLogId;
  String? _afterLogId;
  Uint8List? _beforeBytes;
  Uint8List? _afterBytes;

  Future<void> _loadComparePhotos(List<CompletionLogModel> photoLogs) async {
    if (photoLogs.length < 2) return;
    _beforeLogId ??= photoLogs.last.clientId;
    _afterLogId ??= photoLogs.first.clientId;

    final repo = context.read<LogRepository>();
    final beforeLog = photoLogs.firstWhere(
      (l) => l.clientId == _beforeLogId,
      orElse: () => photoLogs.last,
    );
    final afterLog = photoLogs.firstWhere(
      (l) => l.clientId == _afterLogId,
      orElse: () => photoLogs.first,
    );

    final b = beforeLog.photoRelativePath != null
        ? await repo.readDecryptedProgressPhoto(beforeLog.photoRelativePath!)
        : null;
    final a = afterLog.photoRelativePath != null
        ? await repo.readDecryptedProgressPhoto(afterLog.photoRelativePath!)
        : null;

    if (!mounted) return;
    setState(() {
      _beforeBytes = b;
      _afterBytes = a;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progressState = context.watch<ProgressBloc>().state;
    final routines = context.watch<RoutineBloc>().state.routines;
    final products = context.watch<ShelfBloc>().state.products;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final selectedKey = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
    );
    final selectedLogs = progressState.logsByDay[selectedKey] ?? const [];
    final photoLogs = progressState.photoLogs;
    final dateFmt = DateFormat('yyyy - MM - dd');
    final compactFmt = DateFormat('yyyy-MM-dd');

    if (photoLogs.length >= 2 && (_beforeBytes == null || _afterBytes == null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadComparePhotos(photoLogs);
      });
    }

    final primary = AppColors.primaryOlive(context);
    final outline = AppColors.outlineOlive(context);
    final gridBorder = isDark
        ? AppColors.darkOutline.withValues(alpha: 0.35)
        : const Color(0xFFE7EBE0);

    return SafeArea(
      bottom: false,
      child: BlocListener<ProgressBloc, ProgressState>(
        listenWhen: (prev, curr) =>
            curr.statusMessage != null && prev.statusMessage != curr.statusMessage,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.statusMessage!)),
          );
          context.read<ProgressBloc>().add(const ClearExportMessageEvent());
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Text(
              'Progress',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 18),

            // Streak Metrics Row (Figma 6)
            Row(
              children: [
                _StatTile(
                  value: '${progressState.streakSummary.currentStreak} Days',
                  label: 'Current Streak',
                ),
                const SizedBox(width: 8),
                _StatTile(
                  value: '${progressState.streakSummary.longestStreak} Days',
                  label: 'Longest Streak',
                ),
                const SizedBox(width: 8),
                _StatTile(
                  value: '${progressState.streakSummary.totalCompletions} Times',
                  label: 'Total',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Calendar Card (Figma 6)
            Container(
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(context),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.14),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    // Sage Header Bar ("December 2026")
                    Container(
                      width: double.infinity,
                      color: AppColors.sageCard(context),
                      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_focusedDay),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Previous month',
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            padding: EdgeInsets.zero,
                            icon: Icon(Icons.chevron_left, color: outline),
                            onPressed: () {
                              setState(() {
                                _focusedDay = DateTime(
                                  _focusedDay.year,
                                  _focusedDay.month - 1,
                                  1,
                                );
                              });
                            },
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            padding: EdgeInsets.zero,
                            icon: Icon(Icons.chevron_right, color: outline),
                            onPressed: () {
                              setState(() {
                                _focusedDay = DateTime(
                                  _focusedDay.year,
                                  _focusedDay.month + 1,
                                  1,
                                );
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    TableCalendar<CompletionLogModel>(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2035, 12, 31),
                      focusedDay: _focusedDay,
                      headerVisible: false,
                      availableGestures: AvailableGestures.horizontalSwipe,
                      daysOfWeekHeight: 38,
                      rowHeight: 48,
                      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                      eventLoader: (day) {
                        final k = DateTime(day.year, day.month, day.day);
                        return progressState.logsByDay[k] ?? const [];
                      },
                      onDaySelected: (selected, focused) {
                        setState(() {
                          _selectedDay = selected;
                          _focusedDay = focused;
                        });
                      },
                      onPageChanged: (focused) {
                        setState(() => _focusedDay = focused);
                      },
                      calendarStyle: CalendarStyle(
                        outsideDaysVisible: true,
                        tableBorder: TableBorder(
                          horizontalInside: BorderSide(color: gridBorder, width: 0.8),
                          verticalInside: BorderSide(color: gridBorder, width: 0.8),
                          top: BorderSide(color: gridBorder, width: 0.8),
                        ),
                        markerDecoration: BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                        ),
                        markersMaxCount: 1,
                        markerSize: 5,
                      ),
                      calendarBuilders: CalendarBuilders(
                        dowBuilder: (context, day) {
                          final label = DateFormat.E().format(day);
                          Color color = AppColors.textPrimary(context);
                          if (day.weekday == DateTime.sunday) {
                            color = AppColors.calendarSunday;
                          } else if (day.weekday == DateTime.saturday) {
                            color = AppColors.calendarSaturday;
                          }
                          return Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                right: day.weekday != DateTime.saturday
                                    ? BorderSide(color: gridBorder, width: 0.8)
                                    : BorderSide.none,
                              ),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: color,
                              ),
                            ),
                          );
                        },
                        defaultBuilder: (context, day, focusedDay) {
                          return _CalendarDayCell(
                            day: day,
                            isOutside: false,
                            isSelected: false,
                            isToday: false,
                          );
                        },
                        outsideBuilder: (context, day, focusedDay) {
                          return _CalendarDayCell(
                            day: day,
                            isOutside: true,
                            isSelected: false,
                            isToday: false,
                          );
                        },
                        todayBuilder: (context, day, focusedDay) {
                          return _CalendarDayCell(
                            day: day,
                            isOutside: false,
                            isSelected: false,
                            isToday: true,
                          );
                        },
                        selectedBuilder: (context, day, focusedDay) {
                          return _CalendarDayCell(
                            day: day,
                            isOutside: false,
                            isSelected: true,
                            isToday: false,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Selected Date Logs Section (Figma 6)
            Text(
              '${dateFmt.format(_selectedDay)}   Logs (${selectedLogs.length})',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 10),
            if (selectedLogs.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.sageCard(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'No routine log for the selected date',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 13.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              )
            else
              ...selectedLogs.map((log) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.sageCard(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.sheetSurface(context),
                      child: Text(
                        log.skinConditionEmoji,
                        style: const TextStyle(fontSize: 20),
                      ),
                    ),
                    title: Text(
                      log.routineName,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    subtitle: Text(
                      'Duration: ${log.totalDurationSeconds}s'
                      '${log.notes != null ? "\nNotes: ${log.notes}" : ""}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: outline),
                      onPressed: () => context
                          .read<ProgressBloc>()
                          .add(DeleteCompletionLogEvent(log.clientId)),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 20),

            // FR-3.1: Before / After Photo Comparison (Figma 6)
            Text(
              'Before / After Photo Comparison',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 10),
            if (photoLogs.length < 2)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.sageCard(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Take and save at least 2 photos upon completing a routine to compare Before / After',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _beforeLogId,
                      decoration: const InputDecoration(
                        labelText: 'Before Date',
                        isDense: true,
                      ),
                      items: photoLogs
                          .map(
                            (l) => DropdownMenuItem(
                              value: l.clientId,
                              child: Text(compactFmt.format(l.completedAt.toLocal())),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setState(() {
                          _beforeLogId = val;
                          _beforeBytes = null;
                        });
                        _loadComparePhotos(photoLogs);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _afterLogId,
                      decoration: const InputDecoration(
                        labelText: 'After Date',
                        isDense: true,
                      ),
                      items: photoLogs
                          .map(
                            (l) => DropdownMenuItem(
                              value: l.clientId,
                              child: Text(compactFmt.format(l.completedAt.toLocal())),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setState(() {
                          _afterLogId = val;
                          _afterBytes = null;
                        });
                        _loadComparePhotos(photoLogs);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_beforeBytes != null && _afterBytes != null)
                BeforeAfterComparisonWidget(
                  beforeBytes: _beforeBytes!,
                  afterBytes: _afterBytes!,
                  beforeLabel: compactFmt.format(
                    photoLogs
                        .firstWhere((l) => l.clientId == _beforeLogId,
                            orElse: () => photoLogs.last)
                        .completedAt
                        .toLocal(),
                  ),
                  afterLabel: compactFmt.format(
                    photoLogs
                        .firstWhere((l) => l.clientId == _afterLogId,
                            orElse: () => photoLogs.first)
                        .completedAt
                        .toLocal(),
                  ),
                ),
            ],

            const SizedBox(height: 28),

            // NFR-5.2 Export Buttons (Figma 6)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => context.read<ProgressBloc>().add(
                            ExportCsvEvent(routines: routines, products: products),
                          ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.sheetSurface(context),
                        side: BorderSide(color: outline, width: 1.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _DocBadgeIcon(
                            label: 'CSV',
                            color: outline,
                            filled: true,
                            textColor: isDark
                                ? AppColors.darkOnPrimary
                                : Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'CSV Export',
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => context.read<ProgressBloc>().add(
                            ExportPdfEvent(routines: routines, products: products),
                          ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor:
                            isDark ? AppColors.darkOnPrimary : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _DocBadgeIcon(
                            label: 'PDF',
                            color: isDark
                                ? AppColors.darkOnPrimary
                                : Colors.white,
                            filled: false,
                            textColor: isDark
                                ? AppColors.darkOnPrimary
                                : Colors.white,
                          ),
                          const SizedBox(width: 8),
                          const Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'PDF Export',
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.sageCard(context),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.10),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final DateTime day;
  final bool isOutside;
  final bool isSelected;
  final bool isToday;

  const _CalendarDayCell({
    required this.day,
    required this.isOutside,
    required this.isSelected,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primaryOlive(context);
    Color textColor;

    if (isSelected) {
      textColor = isDark ? AppColors.darkOnPrimary : Colors.white;
    } else if (isOutside) {
      textColor = AppColors.textSecondary(context).withValues(alpha: 0.35);
    } else if (day.weekday == DateTime.sunday) {
      textColor = AppColors.calendarSunday;
    } else if (day.weekday == DateTime.saturday) {
      textColor = AppColors.calendarSaturday;
    } else {
      textColor = AppColors.textPrimary(context);
    }

    return Center(
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: isSelected
            ? BoxDecoration(color: primary, shape: BoxShape.circle)
            : isToday
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: primary, width: 1.4),
                  )
                : null,
        child: Text(
          '${day.day}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

class _DocBadgeIcon extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final Color textColor;

  const _DocBadgeIcon({
    required this.label,
    required this.color,
    required this.filled,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 22,
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: filled ? color : Colors.transparent,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color, width: 1.3),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 6.5,
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}

/// Product Shelf Screen matching Figma 7 (Product Shelf) and Figma 8 (Add new product).
class ProductShelfScreen extends StatelessWidget {
  const ProductShelfScreen({super.key});

  Future<void> _openProductDialog(
    BuildContext context, {
    ProductModel? existing,
  }) async {
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var category = existing?.category ?? ProductCategory.serum;
    var openedDate = existing?.openedDate ?? DateTime.now().toUtc();
    var paoMonths = existing?.paoMonths ?? 12;
    final selectedActives = <String>{...(existing?.activeIngredients ?? const [])};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final primary = AppColors.primaryOlive(ctx);
            final outline = AppColors.outlineOlive(ctx);
            final surface = AppColors.sheetSurface(ctx);
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final localOpened = openedDate.toLocal();
            final formattedOpened =
                '${localOpened.year} - ${localOpened.month} - ${localOpened.day}';

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.90,
              minChildSize: 0.65,
              maxChildSize: 0.95,
              builder: (_, scrollController) {
                return SingleChildScrollView(
                  controller: scrollController,
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 22,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existing == null ? 'Add new product' : 'Edit product',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const _ProductLabel('Brand'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: brandCtrl,
                        decoration: const InputDecoration(
                          hintText: 'eg. Cetaphil',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _ProductLabel('Product Name'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          hintText: 'eg. Gentle Skin Cleanser',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _ProductLabel('Category'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<ProductCategory>(
                        initialValue: category,
                        icon: Icon(Icons.arrow_drop_down, color: outline),
                        items: ProductCategory.values
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c.apiValue,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => category = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Date Opened row (Figma 8)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _ProductLabel('Date Opened:'),
                              const SizedBox(height: 6),
                              Text(
                                formattedOpened,
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 14,
                                  color: AppColors.textSecondary(ctx),
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: openedDate.toLocal(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setModalState(() => openedDate = picked.toUtc());
                              }
                            },
                            child: const Text(
                              'Select Date',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 13.5,
                                color: AppColors.alarmOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Divider(color: outline.withValues(alpha: 0.7), height: 14),
                      const SizedBox(height: 10),

                      const _ProductLabel('PAO period (After opening)'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        initialValue: paoMonths,
                        icon: Icon(Icons.arrow_drop_down, color: outline),
                        items: const [3, 6, 9, 12, 18, 24, 36]
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  '$m M ($m months)',
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => paoMonths = v);
                        },
                      ),
                      const SizedBox(height: 18),

                      const _ProductLabel('Active Ingredients'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: IngredientRules.commonActives.map((act) {
                          final isSel = selectedActives.contains(act);
                          return InkWell(
                            onTap: () {
                              setModalState(() {
                                if (isSel) {
                                  selectedActives.remove(act);
                                } else {
                                  selectedActives.add(act);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isSel ? primary : surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isSel ? primary : outline,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                act,
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 12.5,
                                  color: isSel
                                      ? (isDark ? AppColors.darkOnPrimary : Colors.white)
                                      : AppColors.textSecondary(ctx),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      TextField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Notes (Optional)',
                          hintStyle: TextStyle(fontFamily: 'serif', fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 22),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              if (brandCtrl.text.trim().isEmpty ||
                                  nameCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text('Please enter both Brand and Product Name.'),
                                  ),
                                );
                                return;
                              }
                              final now = DateTime.now().toUtc();
                              final prod = ProductModel(
                                clientId: existing?.clientId ?? const Uuid().v4(),
                                brand: brandCtrl.text.trim(),
                                name: nameCtrl.text.trim(),
                                category: category,
                                activeIngredients: selectedActives.toList(),
                                openedDate: openedDate,
                                paoMonths: paoMonths,
                                notes: notesCtrl.text.trim().isEmpty
                                    ? null
                                    : notesCtrl.text.trim(),
                                createdAt: existing?.createdAt ?? now,
                                updatedAt: now,
                              );
                              context.read<ShelfBloc>().add(SaveProductEvent(prod));
                              Navigator.of(ctx).pop();
                            },
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Save',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Color _statusColor(ExpiryStatus status, bool isDark) {
    switch (status) {
      case ExpiryStatus.active:
        return isDark ? AppColors.statusActiveDark : AppColors.statusActive;
      case ExpiryStatus.expiringSoon:
        return isDark ? AppColors.statusWarningDark : AppColors.statusWarning;
      case ExpiryStatus.expired:
        return isDark ? AppColors.statusDangerDark : AppColors.statusDanger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelfState = context.watch<ShelfBloc>().state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dateFmt = DateFormat('yyyy-MM-dd');
    final primary = AppColors.primaryOlive(context);
    final outline = AppColors.outlineOlive(context);

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: Text(
                  'Product Shelf',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              Expanded(
                child: shelfState.products.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            'No products yet . Tap\n+ to add new product',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              height: 1.45,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: shelfState.products.length,
                        itemBuilder: (context, index) {
                          final prod = shelfState.products[index];
                          final status = prod.expiryStatus();
                          final daysRemaining = prod.daysRemaining();
                          final badgeColor = _statusColor(status, isDark);
                          final daysText = daysRemaining == null
                              ? ''
                              : (daysRemaining <= 0
                                  ? 'Expired ${daysRemaining.abs()} day(s) ago'
                                  : '$daysRemaining day(s) remaining');

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                            decoration: BoxDecoration(
                              color: AppColors.sageCard(context),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.25 : 0.10,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${prod.brand} — ${prod.name}',
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary(context),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: badgeColor),
                                            ),
                                            child: Text(
                                              prod.expiryStatus().apiValue,
                                              style: TextStyle(
                                                color: badgeColor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${prod.category.apiValue} • PAO ${prod.paoMonths}M'
                                        '${prod.expiryDate != null ? " • Exp: ${dateFmt.format(prod.expiryDate!.toLocal())}" : ""}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary(context),
                                        ),
                                      ),
                                      if (daysText.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          daysText,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: badgeColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: Icon(Icons.more_vert, color: outline),
                                  onSelected: (val) {
                                    if (val == 'edit') {
                                      _openProductDialog(context, existing: prod);
                                    } else if (val == 'delete') {
                                      context
                                          .read<ShelfBloc>()
                                          .add(DeleteProductEvent(prod.clientId));
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),

          // Bottom-right "+ Add" button (Figma 7)
          Positioned(
            right: 18,
            bottom: 20,
            child: InkWell(
              onTap: () => _openProductDialog(context),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 96,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '+  Add',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.darkOnPrimary : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductLabel extends StatelessWidget {
  final String text;
  const _ProductLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: 15,
        color: AppColors.textPrimary(context),
      ),
    );
  }
}
