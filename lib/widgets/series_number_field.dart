import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';

/// Text input that supports switching seamlessly between Automatic (series-driven)
/// and Manual entry modes inline.
class SeriesNumberField extends StatefulWidget {
  const SeriesNumberField({
    super.key,
    required this.controller,
    required this.seriesType,
    required this.labelText,
    this.tag,
    this.hintText,
    this.required = true,
    this.isEditing = false,
    this.textInputAction = TextInputAction.next,
    this.onModeChanged,
  });

  final TextEditingController controller;
  final SeriesType seriesType;
  final String labelText;
  final String? tag;
  final String? hintText;
  final bool required;
  final bool isEditing;
  final TextInputAction textInputAction;
  final ValueChanged<SeriesMode>? onModeChanged;

  @override
  State<SeriesNumberField> createState() => _SeriesNumberFieldState();
}

class _SeriesNumberFieldState extends State<SeriesNumberField> {
  late SeriesMode _mode;
  bool _initialized = false;
  String? _lastTag;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      final cfg = ctrl.seriesConfig(widget.seriesType);
      _lastTag = widget.tag;
      if (widget.isEditing) {
        _mode = SeriesMode.manual;
      } else {
        _mode = cfg.mode;
        if (_mode == SeriesMode.auto && widget.controller.text.trim().isEmpty) {
          widget.controller.text =
              ctrl.previewSeriesNumber(widget.seriesType, tag: widget.tag);
        }
      }
      _initialized = true;
    }
  }

  @override
  void didUpdateWidget(covariant SeriesNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isEditing &&
        _mode == SeriesMode.auto &&
        widget.tag != _lastTag) {
      _lastTag = widget.tag;
      final ctrl = SahibScope.of(context);
      final cfg = ctrl.seriesConfig(widget.seriesType);
      if (cfg.includeTag) {
        final next =
            ctrl.previewSeriesNumber(widget.seriesType, tag: widget.tag);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _mode == SeriesMode.auto) {
            widget.controller.text = next;
          }
        });
      }
    }
  }

  void _toggleMode() {
    final ctrl = SahibScope.of(context);
    final cfg = ctrl.seriesConfig(widget.seriesType);
    if (_mode == SeriesMode.auto && !cfg.allowOverride) return;

    setState(() {
      if (_mode == SeriesMode.auto) {
        _mode = SeriesMode.manual;
      } else {
        _mode = SeriesMode.auto;
        widget.controller.text =
            ctrl.previewSeriesNumber(widget.seriesType, tag: widget.tag);
      }
    });
    widget.onModeChanged?.call(_mode);
  }

  void _regenerate() {
    final ctrl = SahibScope.of(context);
    widget.controller.text =
        ctrl.previewSeriesNumber(widget.seriesType, tag: widget.tag);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final cfg = ctrl.seriesConfig(widget.seriesType);
    final isAuto = _mode == SeriesMode.auto;
    final canSwitch = widget.isEditing || !isAuto || cfg.allowOverride;
    final preview = ctrl.previewSeriesNumber(widget.seriesType, tag: widget.tag);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.labelText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary,
                ),
              ),
            ),
            if (isAuto && !widget.isEditing)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _regenerate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 15,
                    color: pal.textMuted,
                  ),
                ),
              ),
            const SizedBox(width: 4),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: canSwitch ? _toggleMode : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: isAuto ? pal.primarySoft : pal.surfaceSubtle,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isAuto ? pal.primary : pal.border,
                    width: 0.9,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAuto ? Icons.auto_awesome_rounded : Icons.edit_outlined,
                      size: 11,
                      color: isAuto ? pal.primary : pal.textSecondary,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      isAuto ? 'Auto' : 'Manual',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isAuto ? pal.primary : pal.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: widget.controller,
          readOnly: isAuto && !cfg.allowOverride,
          textCapitalization: TextCapitalization.characters,
          textInputAction: widget.textInputAction,
          onChanged: (v) {
            if (isAuto && cfg.allowOverride && v.trim().toUpperCase() != preview.toUpperCase()) {
              setState(() => _mode = SeriesMode.manual);
              widget.onModeChanged?.call(_mode);
            }
          },
          decoration: InputDecoration(
            hintText: widget.hintText ?? preview,
            isDense: true,
          ),
          validator: widget.required
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
        ),
      ],
    );
  }
}
