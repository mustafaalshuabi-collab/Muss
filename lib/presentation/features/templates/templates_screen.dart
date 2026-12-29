// ignore_for_file: deprecated_member_use
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

/// Persisted print/document template preferences for the active organization.
class DocumentTemplateSettings {
  const DocumentTemplateSettings({
    this.style = 'classic',
    this.showLogo = true,
    this.showTaxNumber = true,
    this.footerNote = '',
    this.defaultTerms = '',
  });

  final String style;
  final bool showLogo;
  final bool showTaxNumber;
  final String footerNote;
  final String defaultTerms;

  static const DocumentTemplateSettings defaults = DocumentTemplateSettings();

  DocumentTemplateSettings copyWith({
    String? style,
    bool? showLogo,
    bool? showTaxNumber,
    String? footerNote,
    String? defaultTerms,
  }) => DocumentTemplateSettings(
    style: style ?? this.style,
    showLogo: showLogo ?? this.showLogo,
    showTaxNumber: showTaxNumber ?? this.showTaxNumber,
    footerNote: footerNote ?? this.footerNote,
    defaultTerms: defaultTerms ?? this.defaultTerms,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'style': style,
    'show_logo': showLogo,
    'show_tax_number': showTaxNumber,
    'footer_note': footerNote,
    'default_terms': defaultTerms,
  };

  factory DocumentTemplateSettings.fromJson(Map<String, Object?> json) {
    final Object? styleValue = json['style'];
    final String style = const <String>{'classic', 'modern', 'compact'}.contains(
      styleValue,
    )
        ? styleValue! as String
        : DocumentTemplateSettings.defaults.style;
    return DocumentTemplateSettings(
      style: style,
      showLogo: json['show_logo'] is bool
          ? json['show_logo']! as bool
          : DocumentTemplateSettings.defaults.showLogo,
      showTaxNumber: json['show_tax_number'] is bool
          ? json['show_tax_number']! as bool
          : DocumentTemplateSettings.defaults.showTaxNumber,
      footerNote: (json['footer_note'] as String?) ?? '',
      defaultTerms: (json['default_terms'] as String?) ?? '',
    );
  }
}

String templateSettingsKey(String organizationId) =>
    'document_template_$organizationId';

final templateSettingsProvider =
    FutureProvider<DocumentTemplateSettings>((Ref ref) async {
      final Storage storage = await ref.watch(storageProvider.future);
      final Organization? org = await ref.watch(
        activeOrganizationProvider.future,
      );
      ref.watch(dataRevisionProvider);
      if (org == null) return DocumentTemplateSettings.defaults;
      final List<Map<String, Object?>> rows = await storage.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: <Object?>[templateSettingsKey(org.id)],
        limit: 1,
      );
      if (rows.isEmpty) return DocumentTemplateSettings.defaults;
      final String raw = (rows.first['value'] as String?) ?? '';
      if (raw.trim().isEmpty) return DocumentTemplateSettings.defaults;
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          return DocumentTemplateSettings.fromJson(decoded);
        }
      } on FormatException {
        return DocumentTemplateSettings.defaults;
      }
      return DocumentTemplateSettings.defaults;
    });

class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AppUser? user = ref.read(currentUserProvider);
    if (user != null && !user.has(Permissions.settingsManage)) {
      return EmptyState(
        title: s.templates,
        message: s.noPermission,
        icon: Icons.lock_outline,
      );
    }
    final AsyncValue<DocumentTemplateSettings> settings = ref.watch(
      templateSettingsProvider,
    );
    final AsyncValue<Organization?> organization = ref.watch(
      activeOrganizationProvider,
    );
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        Text(s.templates, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          s.templatesSubtitle,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        AsyncView<DocumentTemplateSettings>(
          value: settings,
          onRetry: () => ref.invalidate(templateSettingsProvider),
          builder:
              (
                BuildContext context,
                DocumentTemplateSettings data,
              ) => organization.when(
                loading: () => const LoadingView(),
                error: (Object error, StackTrace _) =>
                    ErrorView(message: '$error'),
                data: (Organization? org) => org == null
                    ? EmptyState(title: s.noDataYet, message: s.initialSetupHint)
                    : _TemplateEditor(
                        key: ValueKey<String>(org.id),
                        organization: org,
                        initial: data,
                      ),
              ),
        ),
      ],
    );
  }
}

class _TemplateEditor extends ConsumerStatefulWidget {
  const _TemplateEditor({
    super.key,
    required this.organization,
    required this.initial,
  });

  final Organization organization;
  final DocumentTemplateSettings initial;

  @override
  ConsumerState<_TemplateEditor> createState() => _TemplateEditorState();
}

class _TemplateEditorState extends ConsumerState<_TemplateEditor> {
  late String _style;
  late bool _showLogo;
  late bool _showTaxNumber;
  late final TextEditingController _footer;
  late final TextEditingController _terms;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _style = widget.initial.style;
    _showLogo = widget.initial.showLogo;
    _showTaxNumber = widget.initial.showTaxNumber;
    _footer = TextEditingController(text: widget.initial.footerNote);
    _terms = TextEditingController(text: widget.initial.defaultTerms);
  }

  @override
  void dispose() {
    _footer.dispose();
    _terms.dispose();
    super.dispose();
  }

  DocumentTemplateSettings get _current => DocumentTemplateSettings(
    style: _style,
    showLogo: _showLogo,
    showTaxNumber: _showTaxNumber,
    footerNote: _footer.text.trim(),
    defaultTerms: _terms.text.trim(),
  );

  Future<void> _persist(DocumentTemplateSettings settings) async {
    final Storage storage = await ref.read(storageProvider.future);
    final String key = templateSettingsKey(widget.organization.id);
    final String encoded = jsonEncode(settings.toJson());
    await storage.transaction((StorageExecutor tx) async {
      final int updated = await tx.update(
        'app_settings',
        <String, Object?>{'value': encoded},
        where: 'key = ?',
        whereArgs: <Object?>[key],
      );
      if (updated == 0) {
        await tx.insert('app_settings', <String, Object?>{
          'key': key,
          'value': encoded,
        });
      }
    });
    if (mounted) ref.invalidate(templateSettingsProvider);
  }

  Future<void> _save() async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    setState(() => _saving = true);
    try {
      await _persist(_current);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.templateSaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFailure(context, error);
    }
  }

  Future<void> _reset() async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    setState(() {
      _saving = true;
      _style = DocumentTemplateSettings.defaults.style;
      _showLogo = DocumentTemplateSettings.defaults.showLogo;
      _showTaxNumber = DocumentTemplateSettings.defaults.showTaxNumber;
      _footer.clear();
      _terms.clear();
    });
    try {
      await _persist(DocumentTemplateSettings.defaults);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.templateReset)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final Widget form = SectionCard(
      title: s.documentTemplates,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DropdownButtonFormField<String>(
            initialValue: _style,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.templateStyle),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: 'classic',
                child: Text(s.templateClassic),
              ),
              DropdownMenuItem<String>(
                value: 'modern',
                child: Text(s.templateModern),
              ),
              DropdownMenuItem<String>(
                value: 'compact',
                child: Text(s.templateCompact),
              ),
            ],
            onChanged: (String? value) {
              if (value == null) return;
              setState(() => _style = value);
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.showLogo),
            value: _showLogo,
            onChanged: (bool value) => setState(() => _showLogo = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.showTaxNumber),
            value: _showTaxNumber,
            onChanged: (bool value) =>
                setState(() => _showTaxNumber = value),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _footer,
            maxLines: 2,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: s.footerNote,
              hintText: s.templateDefaultFooter,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _terms,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: s.defaultTerms,
              hintText: s.templateDefaultTerms,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(s.save),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : _reset,
                icon: const Icon(Icons.restore_outlined),
                label: Text(s.resetTemplate),
              ),
            ],
          ),
        ],
      ),
    );
    final Widget preview = SectionCard(
      title: s.templatePreview,
      child: _TemplatePreview(
        organization: widget.organization,
        settings: _current,
      ),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 840) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: form),
              const SizedBox(width: 14),
              Expanded(child: preview),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            form,
            const SizedBox(height: 14),
            preview,
          ],
        );
      },
    );
  }
}

class _TemplatePreview extends StatelessWidget {
  const _TemplatePreview({required this.organization, required this.settings});

  final Organization organization;
  final DocumentTemplateSettings settings;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool modern = settings.style == 'modern';
    final bool compact = settings.style == 'compact';
    final Color accent = modern ? AppColors.primaryBlue : theme.colorScheme.onSurface;
    final Color border = modern
        ? AppColors.primaryBlue.withValues(alpha: 0.35)
        : theme.dividerColor;
    final String footer = settings.footerNote.trim().isEmpty
        ? s.templateDefaultFooter
        : settings.footerNote.trim();
    final String terms = settings.defaultTerms.trim().isEmpty
        ? s.templateDefaultTerms
        : settings.defaultTerms.trim();
    final double baseSize = compact ? 10.5 : 12;
    final double logoSize = compact ? 38 : 54;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: modern ? 1.4 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (modern)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: compact ? 10 : 14,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.heroGradient),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  if (settings.showLogo) ...<Widget>[
                    _logo(logoSize),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          organization.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: compact ? 13 : 15,
                          ),
                        ),
                        Text(
                          s.invoice,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: baseSize,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: <Widget>[
                if (settings.showLogo) ...<Widget>[
                  _logo(logoSize),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        organization.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 13 : 15,
                        ),
                      ),
                      Text(
                        s.invoice,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.7),
                          fontSize: baseSize,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (settings.showTaxNumber) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              '${s.taxNumber}: '
              '${organization.taxId.trim().isEmpty ? '—' : organization.taxId}',
              style: TextStyle(fontSize: baseSize),
            ),
          ],
          SizedBox(height: compact ? 10 : 14),
          Text(
            '${s.customer}: —',
            style: TextStyle(fontSize: baseSize),
          ),
          const SizedBox(height: 8),
          Table(
            border: TableBorder.all(color: border),
            columnWidths: const <int, TableColumnWidth>{
              0: FlexColumnWidth(2),
              1: FlexColumnWidth(),
              2: FlexColumnWidth(),
            },
            children: <TableRow>[
              TableRow(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.06),
                ),
                children: <Widget>[
                  _cell(s.description, baseSize, bold: true),
                  _cell(s.quantity, baseSize, bold: true),
                  _cell(s.amount, baseSize, bold: true, end: true),
                ],
              ),
              TableRow(
                children: <Widget>[
                  _cell(s.product, baseSize),
                  _cell('1', baseSize),
                  _cell('0.00', baseSize, end: true),
                ],
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 14),
          Text(
            terms,
            style: TextStyle(
              fontSize: baseSize,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          Divider(color: border),
          const SizedBox(height: 6),
          Text(
            footer,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: baseSize,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _logo(double size) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Image.asset(
      'assets/images/muss_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    ),
  );

  Widget _cell(
    String text,
    double fontSize, {
    bool bold = false,
    bool end = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    child: Text(
      text,
      textAlign: end ? TextAlign.end : TextAlign.start,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      ),
    ),
  );
}
