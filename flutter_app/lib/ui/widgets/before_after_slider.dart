import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

/// FR-3.1: Before / After Photo Comparison via Split Slider or Side-by-Side view.
class BeforeAfterComparisonWidget extends StatefulWidget {
  final Uint8List beforeBytes;
  final Uint8List afterBytes;
  final String beforeLabel;
  final String afterLabel;

  const BeforeAfterComparisonWidget({
    super.key,
    required this.beforeBytes,
    required this.afterBytes,
    required this.beforeLabel,
    required this.afterLabel,
  });

  @override
  State<BeforeAfterComparisonWidget> createState() =>
      _BeforeAfterComparisonWidgetState();
}

class _BeforeAfterComparisonWidgetState
    extends State<BeforeAfterComparisonWidget> {
  bool _sliderMode = true;
  double _splitRatio = 0.5;

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primaryOlive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.sageCard(context);
              }
              return AppColors.sheetSurface(context);
            }),
            side: WidgetStatePropertyAll(
              BorderSide(color: AppColors.outlineOlive(context)),
            ),
          ),
          segments: const [
            ButtonSegment<bool>(
              value: true,
              icon: Icon(Icons.compare),
              label: Text('Slider'),
            ),
            ButtonSegment<bool>(
              value: false,
              icon: Icon(Icons.view_column),
              label: Text('Side-by-Side'),
            ),
          ],
          selected: {_sliderMode},
          onSelectionChanged: (values) {
            setState(() => _sliderMode = values.first);
          },
        ),
        const SizedBox(height: 12),
        if (!_sliderMode)
          Row(
            children: [
              Expanded(
                child: _PhotoCard(
                  bytes: widget.beforeBytes,
                  label: 'Before (${widget.beforeLabel})',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PhotoCard(
                  bytes: widget.afterBytes,
                  label: 'After (${widget.afterLabel})',
                ),
              ),
            ],
          )
        else
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 260,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final dividerX = width * _splitRatio;
                      return GestureDetector(
                        onHorizontalDragUpdate: (details) {
                          setState(() {
                            _splitRatio = (details.localPosition.dx / width)
                                .clamp(0.05, 0.95);
                          });
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(widget.afterBytes, fit: BoxFit.cover),
                            ClipRect(
                              clipper: _LeftSplitClipper(_splitRatio),
                              child: Image.memory(
                                widget.beforeBytes,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              left: dividerX - 1.5,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 3,
                                color: Colors.white,
                              ),
                            ),
                            Positioned(
                              left: 8,
                              top: 8,
                              child: _TagPill('Before: ${widget.beforeLabel}'),
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: _TagPill('After: ${widget.afterLabel}'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Slider(
                activeColor: primary,
                value: _splitRatio,
                min: 0.05,
                max: 0.95,
                onChanged: (val) => setState(() => _splitRatio = val),
              ),
            ],
          ),
      ],
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  final double ratio;
  _LeftSplitClipper(this.ratio);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * ratio, size.height);
  }

  @override
  bool shouldReclip(covariant _LeftSplitClipper oldClipper) {
    return oldClipper.ratio != ratio;
  }
}

class _TagPill extends StatelessWidget {
  final String text;
  const _TagPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final Uint8List bytes;
  final String label;

  const _PhotoCard({required this.bytes, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
