import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/completion_log_model.dart';
import '../../repositories/log_repository.dart';

/// FR-3.1: Before / After ဓာတ်ပုံနှစ်ခုကို Side-by-Side သို့မဟုတ်
/// Interactive Slider ဖြင့် နှိုင်းယှဉ်ကြည့်ရှုနိုင်သော Widget ဖြစ်သည်။
class BeforeAfterCompareWidget extends StatefulWidget {
  final List<CompletionLogModel> photoLogs;
  final LogRepository logRepository;

  const BeforeAfterCompareWidget({
    super.key,
    required this.photoLogs,
    required this.logRepository,
  });

  @override
  State<BeforeAfterCompareWidget> createState() => _BeforeAfterCompareWidgetState();
}

class _BeforeAfterCompareWidgetState extends State<BeforeAfterCompareWidget> {
  int _beforeIndex = 0;
  int _afterIndex = 0;
  bool _sliderMode = true;
  double _sliderPosition = 0.5;
  Uint8List? _beforeBytes;
  Uint8List? _afterBytes;

  @override
  void initState() {
    super.initState();
    _initIndices();
  }

  @override
  void didUpdateWidget(covariant BeforeAfterCompareWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoLogs.length != widget.photoLogs.length) {
      _initIndices();
    }
  }

  void _initIndices() {
    if (widget.photoLogs.isEmpty) return;
    _afterIndex = 0; // နောက်ဆုံးရိုက်ထားသော ပုံ (Logs are sorted newest first)
    _beforeIndex = widget.photoLogs.length > 1 ? widget.photoLogs.length - 1 : 0;
    _loadImages();
  }

  Future<void> _loadImages() async {
    if (widget.photoLogs.isEmpty) return;
    final bPath = widget.photoLogs[_beforeIndex].photoRelativePath;
    final aPath = widget.photoLogs[_afterIndex].photoRelativePath;
    final bData = bPath != null ? await widget.logRepository.readDecryptedProgressPhoto(bPath) : null;
    final aData = aPath != null ? await widget.logRepository.readDecryptedProgressPhoto(aPath) : null;
    if (!mounted) return;
    setState(() {
      _beforeBytes = bData;
      _afterBytes = aData;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photoLogs.length < 2) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.compare_outlined, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Before / After နှိုင်းယှဉ်ကြည့်ရန် Progress ဓာတ်ပုံ အနည်းဆုံး ၂ ပုံ ရှိရန် လိုအပ်ပါသည်။ (လက်ရှိ: ${widget.photoLogs.length} ပုံ)',
                ),
              ),
            ],
          ),
        ),
      );
    }

    final df = DateFormat('yyyy-MM-dd');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Before / After နှိုင်းယှဉ်မှု',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Slider')),
                    ButtonSegment(value: false, label: Text('ဘေးချင်းယှဉ်')),
                  ],
                  selected: {_sliderMode},
                  onSelectionChanged: (v) => setState(() => _sliderMode = v.first),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _beforeIndex,
                    decoration: const InputDecoration(labelText: 'Before ရက်စွဲ', isDense: true),
                    items: List.generate(
                      widget.photoLogs.length,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(df.format(widget.photoLogs[i].completedAt.toLocal())),
                      ),
                    ),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _beforeIndex = v);
                      _loadImages();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _afterIndex,
                    decoration: const InputDecoration(labelText: 'After ရက်စွဲ', isDense: true),
                    items: List.generate(
                      widget.photoLogs.length,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(df.format(widget.photoLogs[i].completedAt.toLocal())),
                      ),
                    ),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _afterIndex = v);
                      _loadImages();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_beforeBytes == null || _afterBytes == null)
              const SizedBox(
                height: 180,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_sliderMode)
              _buildSliderCompare()
            else
              _buildSideBySideCompare(),
          ],
        ),
      ),
    );
  }

  Widget _buildSideBySideCompare() {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              const Text('Before', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(_beforeBytes!, height: 200, fit: BoxFit.cover),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            children: [
              const Text('After', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(_afterBytes!, height: 200, fit: BoxFit.cover),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliderCompare() {
    return Column(
      children: [
        SizedBox(
          height: 240,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _sliderPosition =
                        (details.localPosition.dx / width).clamp(0.05, 0.95);
                  });
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(_afterBytes!, fit: BoxFit.cover),
                      ClipRect(
                        clipper: _LeftSplitClipper(_sliderPosition),
                        child: Image.memory(_beforeBytes!, fit: BoxFit.cover),
                      ),
                      Positioned(
                        left: width * _sliderPosition - 1.5,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 3, color: Colors.white),
                      ),
                      Positioned(
                        left: width * _sliderPosition - 16,
                        top: 104,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.drag_handle, size: 18, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Slider(
          value: _sliderPosition,
          min: 0.05,
          max: 0.95,
          onChanged: (v) => setState(() => _sliderPosition = v),
        ),
      ],
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  final double fraction;
  _LeftSplitClipper(this.fraction);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(covariant _LeftSplitClipper oldClipper) => oldClipper.fraction != fraction;
}
