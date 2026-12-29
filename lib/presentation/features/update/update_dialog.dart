// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/update/update_models.dart';
import 'package:muss/presentation/features/update/update_error_text.dart';
import 'package:muss/presentation/providers/update_providers.dart';

class UpdateDialog extends ConsumerStatefulWidget {
  const UpdateDialog({super.key});

  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> {
  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final UpdateState state = ref.watch(updateControllerProvider);
    final UpdateRelease? release = state.release;
    final AsyncValue<InstalledVersion> installedValue = ref.watch(
      installedVersionProvider,
    );
    final InstalledVersion? installed = installedValue.when(
      data: (InstalledVersion value) => value,
      loading: () => null,
      error: (Object _, StackTrace _) => null,
    );

    ref.listen<UpdateState>(updateControllerProvider, (
      UpdateState? previous,
      UpdateState next,
    ) {
      if (next.phase == UpdatePhase.awaitingInstall &&
          previous?.phase != UpdatePhase.awaitingInstall) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        });
      }
    });

    final bool readyHeader =
        state.phase == UpdatePhase.readyToInstall && state.playDownloaded;
    final LocalizedReleaseNotes? notes = release?.releaseNotes.forLanguage(
      locale.languageCode,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: theme.colorScheme.surface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        AppColors.navy,
                        Color(0xFF145A8D),
                      ],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          readyHeader
                              ? Icons.task_alt_rounded
                              : Icons.system_update_alt_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              readyHeader
                                  ? s.updateReadyTitle
                                  : s.updateAvailableTitle,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            if (release != null) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                '${s.latestVersion}: ${release.versionName} (${release.versionCode})',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (release != null)
                          _VersionComparison(
                            current: installed,
                            release: release,
                          ),
                        if (state.mandatory) ...<Widget>[
                          const SizedBox(height: 12),
                          _NoticeBanner(
                            icon: Icons.priority_high_rounded,
                            color: AppColors.amber,
                            text: s.mandatoryUpdate,
                          ),
                        ],
                        if (notes != null) ...<Widget>[
                          const SizedBox(height: 18),
                          Text(
                            s.whatsNew,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            notes.summary,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                            ),
                          ),
                          _NotesSection(
                            title: s.newFeatures,
                            icon: Icons.auto_awesome_rounded,
                            color: AppColors.teal,
                            items: notes.newFeatures,
                          ),
                          _NotesSection(
                            title: s.improvements,
                            icon: Icons.trending_up_rounded,
                            color: const Color(0xFF1F6FB2),
                            items: notes.improvements,
                          ),
                          _NotesSection(
                            title: s.bugFixes,
                            icon: Icons.bug_report_outlined,
                            color: AppColors.danger,
                            items: notes.bugFixes,
                          ),
                        ],
                        if (release == null &&
                            state.phase == UpdatePhase.readyToInstall) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            s.restartToInstallHint,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ],
                        if (state.phase == UpdatePhase.downloading) ...<Widget>[
                          const SizedBox(height: 16),
                          _DownloadProgress(
                            progress: state.progress,
                            label: _progressLabel(s, state.progress),
                          ),
                        ],
                        if (state.phase == UpdatePhase.installing) ...<Widget>[
                          const SizedBox(height: 16),
                          _DownloadProgress(
                            progress: null,
                            label: s.installingUpdate,
                          ),
                        ],
                        if (state.phase == UpdatePhase.readyToInstall &&
                            !state.requiresPermission) ...<Widget>[
                          const SizedBox(height: 16),
                          _NoticeBanner(
                            icon: Icons.verified_rounded,
                            color: AppColors.success,
                            text:
                                '${s.updateDownloaded}\n${state.playDownloaded ? s.restartToInstallHint : s.updateInstallHint}',
                          ),
                        ],
                        if (state.requiresPermission) ...<Widget>[
                          const SizedBox(height: 16),
                          _NoticeBanner(
                            icon: Icons.admin_panel_settings_outlined,
                            color: AppColors.amber,
                            text: s.updateErrorPermission,
                          ),
                        ],
                        if (state.error != null &&
                            (state.phase == UpdatePhase.failed ||
                                state.phase == UpdatePhase.checkFailed)) ...<Widget>[
                          const SizedBox(height: 16),
                          _NoticeBanner(
                            icon: Icons.error_outline_rounded,
                            color: AppColors.danger,
                            text: updateFailureMessage(s, state.error!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                _DialogActions(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _progressLabel(AppStrings s, double? progress) {
    if (progress == null) return s.downloadingUpdate;
    final int percent = (progress.clamp(0.0, 1.0) * 100).round();
    return '${s.downloadingUpdate} $percent%';
  }
}

class _DialogActions extends ConsumerWidget {
  const _DialogActions({required this.state});

  final UpdateState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final UpdateController controller = ref.read(
      updateControllerProvider.notifier,
    );
    final List<Widget> buttons = <Widget>[];
    switch (state.phase) {
      case UpdatePhase.awaitingInstall:
        buttons.add(
          FilledButton(
            onPressed: () {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            },
            child: Text(s.close),
          ),
        );
      case UpdatePhase.downloading:
        if (state.progress != null) {
          buttons.add(
            OutlinedButton(
              onPressed: controller.cancelDownload,
              child: Text(s.cancelDownload),
            ),
          );
        }
      case UpdatePhase.installing:
        break;
      case UpdatePhase.readyToInstall:
        if (!state.mandatory) {
          buttons.add(
            TextButton(
              onPressed: () async {
                await controller.remindLater();
                if (context.mounted && Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Text(s.remindMeLater),
            ),
          );
        }
        if (state.requiresPermission) {
          buttons.add(
            FilledButton.icon(
              onPressed: () async {
                await controller.openInstallPermissionSettings();
              },
              icon: const Icon(Icons.settings_outlined),
              label: Text(s.openInstallSettings),
            ),
          );
        } else {
          buttons.add(
            FilledButton.icon(
              onPressed: () async {
                await controller.installReady();
              },
              icon: Icon(
                state.playDownloaded
                    ? Icons.restart_alt_rounded
                    : Icons.install_mobile_rounded,
              ),
              label: Text(
                state.playDownloaded ? s.restartAndInstall : s.installUpdate,
              ),
            ),
          );
        }
      case UpdatePhase.failed:
      case UpdatePhase.available:
        if (!state.mandatory) {
          buttons.add(
            TextButton(
              onPressed: () async {
                await controller.remindLater();
                if (context.mounted && Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Text(s.remindMeLater),
            ),
          );
        }
        buttons.add(
          FilledButton.icon(
            onPressed: () async {
              await controller.updateNow();
            },
            icon: Icon(
              state.phase == UpdatePhase.failed
                  ? Icons.refresh_rounded
                  : Icons.system_update_alt_rounded,
            ),
            label: Text(
              state.phase == UpdatePhase.failed ? s.retry : s.updateNow,
            ),
          ),
        );
      case UpdatePhase.idle:
      case UpdatePhase.checking:
      case UpdatePhase.upToDate:
      case UpdatePhase.checkFailed:
        buttons.add(
          FilledButton(
            onPressed: () {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            },
            child: Text(s.close),
          ),
        );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: buttons,
      ),
    );
  }
}

class _VersionComparison extends StatelessWidget {
  const _VersionComparison({required this.current, required this.release});

  final InstalledVersion? current;
  final UpdateRelease release;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final String currentText = current == null
        ? '—'
        : '${current!.versionName} (${current!.versionCode})';
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        _VersionPill(
          label: s.currentVersion,
          value: currentText,
          highlighted: false,
        ),
        _VersionPill(
          label: s.latestVersion,
          value: '${release.versionName} (${release.versionCode})',
          highlighted: true,
        ),
      ],
    );
  }
}

class _VersionPill extends StatelessWidget {
  const _VersionPill({
    required this.label,
    required this.value,
    required this.highlighted,
  });

  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: highlighted
            ? accent.withValues(alpha: 0.12)
            : theme.colorScheme.onSurface.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted
              ? accent.withValues(alpha: 0.45)
              : theme.colorScheme.onSurface.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: highlighted ? accent : theme.colorScheme.onSurface,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesSection extends StatelessWidget {
  const _NotesSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map(
            (String item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 8, left: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.progress, required this.label});

  final double? progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress?.clamp(0.0, 1.0),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
