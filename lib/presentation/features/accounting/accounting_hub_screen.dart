// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/router/app_router.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

class _HubLink {
  const _HubLink({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.permission,
    this.query,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final String permission;
  final Map<String, String>? query;
}

class AccountingHubScreen extends ConsumerWidget {
  const AccountingHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AppUser? user = ref.read(currentUserProvider);
    bool booleanAllowed(String permission) =>
        user == null || user.has(permission);
    final List<_HubLink> links = <_HubLink>[
      _HubLink(
        title: s.accounts,
        subtitle: s.chartOfAccounts,
        icon: Icons.account_tree_outlined,
        route: AppRoutes.accounts,
        permission: Permissions.accountView,
      ),
      _HubLink(
        title: s.journal,
        subtitle: s.journalEntries,
        icon: Icons.menu_book_outlined,
        route: AppRoutes.journal,
        permission: Permissions.journalView,
      ),
      _HubLink(
        title: s.generalLedger,
        subtitle: s.openLedger,
        icon: Icons.auto_stories_outlined,
        route: AppRoutes.reports,
        permission: Permissions.reportsView,
        query: const <String, String>{'report': 'general_ledger'},
      ),
      _HubLink(
        title: s.financialReports,
        subtitle: s.openReports,
        icon: Icons.bar_chart_outlined,
        route: AppRoutes.reports,
        permission: Permissions.reportsView,
      ),
      _HubLink(
        title: s.costCenters,
        subtitle: s.openCostCenters,
        icon: Icons.center_focus_strong_outlined,
        route: AppRoutes.costCenters,
        permission: Permissions.accountView,
      ),
      _HubLink(
        title: s.budgets,
        subtitle: s.openBudgets,
        icon: Icons.savings_outlined,
        route: AppRoutes.budgets,
        permission: Permissions.reportsView,
      ),
      _HubLink(
        title: s.periods,
        subtitle: s.openPeriods,
        icon: Icons.date_range_outlined,
        route: AppRoutes.settings,
        permission: Permissions.settingsManage,
      ),
    ].where((_HubLink link) => booleanAllowed(link.permission)).toList();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        Text(s.accounting, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          s.accountingHubHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.accountingOverview,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: links
                .map(
                  (_HubLink link) => SizedBox(
                    width: 240,
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          if (link.query == null) {
                            context.go(link.route);
                          } else {
                            context.go(
                              Uri(
                                path: link.route,
                                queryParameters: link.query,
                              ).toString(),
                            );
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  link.icon,
                                  size: 20,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      link.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      link.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
