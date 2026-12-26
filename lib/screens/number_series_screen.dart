import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class NumberSeriesScreen extends StatefulWidget {
  const NumberSeriesScreen({super.key});

  @override
  State<NumberSeriesScreen> createState() => _NumberSeriesScreenState();
}

class _NumberSeriesScreenState extends State<NumberSeriesScreen> {
  final _urlCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      _urlCtrl.text = ctrl.gstApiUrl;
      _keyCtrl.text = ctrl.gstApiKey;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _saveGstApi() {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final err = ctrl.setGstApiConfig(
      urlTemplate: _urlCtrl.text,
      apiKey: _keyCtrl.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              (_urlCtrl.text.trim().isEmpty
                  ? 'Cleared GST API URL (using local GSTIN checksum decoder).'
                  : 'Saved GST API settings & logged in Audit Trail.'),
        ),
        backgroundColor: err != null ? pal.danger : pal.success,
      ),
    );
  }

  void _confirmReset() {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Series?'),
        content: const Text(
          'Restore default Auto/Manual numbering formats and sequence prefixes for all SKU, Batch, and Voucher series?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ctrl.resetNumberSeriesDefaults();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('All numbering series reset to defaults.'),
                  backgroundColor: pal.success,
                ),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final seriesList = ctrl.allNumberSeries;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Number Series & GST'),
        actions: [
          IconButton(
            tooltip: 'Reset defaults',
            onPressed: _confirmReset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: [
          FormSectionCard(
            title: 'SKU, Batch & Voucher Series',
            subtitle: 'Tap any series to switch Auto/Manual or customize format',
            icon: Icons.tag_rounded,
            children: [
              for (int i = 0; i < seriesList.length; i++) ...[
                _SeriesTile(
                  config: seriesList[i],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          EditNumberSeriesScreen(config: seriesList[i]),
                    ),
                  ),
                ),
                if (i < seriesList.length - 1) const Divider(height: 16),
              ],
            ],
          ),
          const SizedBox(height: 14),
          FormSectionCard(
            title: 'GST Lookup API (Optional)',
            subtitle:
                'Connect a live GSTIN API (e.g. GSTINCheck, AppyFlow, or your server) for automatic taxpayer name & address fetch',
            icon: Icons.cloud_sync_outlined,
            accentColor: pal.success,
            children: [
              TextField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'API Endpoint URL Template',
                  hintText: 'https://api.example.com/gst/{gstin}',
                  helperText: 'Use {gstin} placeholder where the GSTIN goes',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _keyCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'API Key / Bearer Token (optional)',
                  hintText: 'Sent as Authorization & x-api-key header',
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _saveGstApi,
                  icon: const Icon(Icons.save_outlined, size: 17),
                  label: const Text('Save GST API'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SeriesTile extends StatelessWidget {
  const _SeriesTile({required this.config, required this.onTap});

  final NumberSeriesConfig config;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final isAuto = config.mode == SeriesMode.auto;
    final sampleTag = config.type == SeriesType.bulkSku ? 'TNK' : 'TEC';
    final preview = config.formatNumber(tag: sampleTag);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          config.type.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: pal.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: config.mode.label,
                        backgroundColor:
                            isAuto ? pal.primarySoft : pal.surfaceSubtle,
                        textColor: isAuto ? pal.primary : pal.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isAuto ? 'Next: $preview' : 'Manual entry (hint: $preview)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isAuto ? pal.primary : pal.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: pal.textMuted),
          ],
        ),
      ),
    );
  }
}

class EditNumberSeriesScreen extends StatefulWidget {
  const EditNumberSeriesScreen({super.key, required this.config});

  final NumberSeriesConfig config;

  @override
  State<EditNumberSeriesScreen> createState() => _EditNumberSeriesScreenState();
}

class _EditNumberSeriesScreenState extends State<EditNumberSeriesScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prefixCtrl;
  late final TextEditingController _suffixCtrl;
  late final TextEditingController _nextSeqCtrl;

  late SeriesMode _mode;
  late String _separator;
  late bool _includeTag;
  late SeriesDateFormat _dateFormat;
  late int _padding;
  late bool _allowOverride;

  @override
  void initState() {
    super.initState();
    final c = widget.config;
    _prefixCtrl = TextEditingController(text: c.prefix);
    _suffixCtrl = TextEditingController(text: c.suffix);
    _nextSeqCtrl = TextEditingController(text: c.nextSequence.toString());
    _mode = c.mode;
    _separator = c.separator;
    _includeTag = c.includeTag;
    _dateFormat = c.dateFormat;
    _padding = c.padding;
    _allowOverride = c.allowOverride;
  }

  @override
  void dispose() {
    _prefixCtrl.dispose();
    _suffixCtrl.dispose();
    _nextSeqCtrl.dispose();
    super.dispose();
  }

  NumberSeriesConfig _buildDraft() {
    return widget.config.copyWith(
      mode: _mode,
      prefix: _prefixCtrl.text.trim().toUpperCase(),
      separator: _separator,
      includeTag: _includeTag,
      dateFormat: _dateFormat,
      nextSequence: int.tryParse(_nextSeqCtrl.text.trim()) ?? 1,
      padding: _padding,
      suffix: _suffixCtrl.text.trim().toUpperCase(),
      allowOverride: _allowOverride,
    );
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final draft = _buildDraft();
    final err = ctrl.updateNumberSeries(draft);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Updated ${draft.type.label} series & logged.'),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final draft = _buildDraft();
    final sampleTag =
        widget.config.type == SeriesType.bulkSku ? 'TNK' : 'TEC';
    final preview = draft.formatNumber(tag: sampleTag);

    return Scaffold(
      appBar: AppBar(title: Text(widget.config.type.label)),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pal.primarySoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pal.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LIVE PREVIEW',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: pal.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: pal.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.config.type.description,
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Mode & Format',
              icon: Icons.tune_rounded,
              children: [
                Text(
                  'Default Entry Mode',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<SeriesMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: SeriesMode.auto,
                        icon: Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text('Automatic', maxLines: 1),
                      ),
                      ButtonSegment(
                        value: SeriesMode.manual,
                        icon: Icon(Icons.edit_outlined, size: 16),
                        label: Text('Manual', maxLines: 1),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                ),
                const SizedBox(height: 14),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _prefixCtrl,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Prefix',
                      hintText: 'RM / MRN / PRD',
                    ),
                  ),
                  second: TextFormField(
                    controller: _suffixCtrl,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Suffix (optional)',
                      hintText: 'PB / A',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: DropdownButtonFormField<String>(
                    initialValue: _separator,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Separator'),
                    items: const [
                      DropdownMenuItem(value: '-', child: Text('Dash ( - )')),
                      DropdownMenuItem(value: '/', child: Text('Slash ( / )')),
                      DropdownMenuItem(value: '', child: Text('None')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _separator = v);
                    },
                  ),
                  second: DropdownButtonFormField<SeriesDateFormat>(
                    initialValue: _dateFormat,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Date Part'),
                    items: SeriesDateFormat.values
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              d == SeriesDateFormat.none
                                  ? 'None'
                                  : '${d.label} (${d.example})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _dateFormat = v);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _nextSeqCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Next Sequence No. *',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1) return 'Enter 1 or more';
                      return null;
                    },
                  ),
                  second: DropdownButtonFormField<int>(
                    initialValue: _padding,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Digit Padding'),
                    items: const [
                      DropdownMenuItem(value: 2, child: Text('2 digits (01)')),
                      DropdownMenuItem(value: 3, child: Text('3 digits (001)')),
                      DropdownMenuItem(value: 4, child: Text('4 digits (0001)')),
                      DropdownMenuItem(value: 5, child: Text('5 digits (00001)')),
                      DropdownMenuItem(value: 6, child: Text('6 digits (000001)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _padding = v);
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Include Category / Tank Tag',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Adds short tag like TEC, SOL, EMU, TNK, IBC',
                    style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                  ),
                  value: _includeTag,
                  onChanged: (v) => setState(() => _includeTag = v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Allow Manual Override',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Staff can tap Manual inline even in Auto mode (e.g. supplier batch no.)',
                    style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                  ),
                  value: _allowOverride,
                  onChanged: (v) => setState(() => _allowOverride = v),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Save Series'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
