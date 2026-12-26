// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/theme/app_theme.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/router/app_router.dart';

class _NavItem {
  const _NavItem(this.path, this.icon, this.label);

  final String path;
  final IconData icon;
  final String Function(AppStrings s) label;
}

final List<_NavItem> _mobileNav = <_NavItem>[
  _NavItem(AppRoutes.dashboard, Icons.dashboard_outlined, (s) => s.dashboard),
  _NavItem(AppRoutes.sales, Icons.receipt_long_outlined, (s) => s.sales),
  _NavItem(
    AppRoutes.purchases,
    Icons.shopping_cart_outlined,
    (s) => s.purchases,
  ),
  _NavItem(AppRoutes.inventory, Icons.inventory_2_outlined, (s) => s.inventory),
  _NavItem(AppRoutes.reports, Icons.bar_chart_outlined, (s) => s.reports),
];

final List<_NavItem> _secondaryNav = <_NavItem>[
  _NavItem(AppRoutes.accounts, Icons.account_tree_outlined, (s) => s.accounts),
  _NavItem(AppRoutes.journal, Icons.book_outlined, (s) => s.journal),
  _NavItem(AppRoutes.contacts, Icons.people_outline, (s) => s.contacts),
  _NavItem(
    AppRoutes.cash,
    Icons.account_balance_wallet_outlined,
    (s) => s.cash,
  ),
  _NavItem(AppRoutes.payroll, Icons.badge_outlined, (s) => s.payroll),
  _NavItem(AppRoutes.assets, Icons.business_outlined, (s) => s.assets),
  _NavItem(AppRoutes.budgets, Icons.savings_outlined, (s) => s.budgets),
  _NavItem(AppRoutes.settings, Icons.settings_outlined, (s) => s.settings),
];

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  bool _allowed(_NavItem item, AppUser? user) {
    final String? permission = requiredPermission(item.path);
    return permission == null || user == null || user.has(permission);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final Locale locale = ref.watch(localeProvider);
    final AppUser? user = ref.read(currentUserProvider);
    final List<_NavItem> railItems = <_NavItem>[
      ..._mobileNav,
      ..._secondaryNav,
    ].where((_NavItem item) => _allowed(item, user)).toList();
    final List<_NavItem> mobileItems = _mobileNav
        .where((_NavItem item) => _allowed(item, user))
        .toList();
    final List<_NavItem> moreItems = _secondaryNav
        .where((_NavItem item) => _allowed(item, user))
        .toList();
    final _NavItem current = railItems.firstWhere(
      (_NavItem item) => item.path == location,
      orElse: () => railItems.first,
    );
    final bool isWide = MediaQuery.sizeOf(context).width >= 900;
    final int railIndex = railItems.indexWhere(
      (_NavItem item) => item.path == current.path,
    );
    final int mobileIndex = mobileItems.indexWhere(
      (_NavItem item) => item.path == current.path,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/images/muss_logo.png',
                width: 26,
                height: 26,
                fit: BoxFit.contain,
                semanticLabel: s.appName,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                '${s.appName} · ${current.label(s)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Text(
                  '${user.displayName} (${user.role.name})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          if (!isWide && moreItems.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: s.more,
              icon: const Icon(Icons.more_vert),
              onSelected: (String path) => context.go(path),
              itemBuilder: (BuildContext context) => moreItems
                  .map(
                    (_NavItem item) => PopupMenuItem<String>(
                      value: item.path,
                      child: Row(
                        children: <Widget>[
                          Icon(item.icon, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.label(s),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (user != null)
            IconButton(
              tooltip: s.signOut,
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await ref.read(localAuthServiceProvider).signOut();
                ref.read(currentUserProvider.notifier).setUser(null);
                ref.invalidate(authGateProvider);
              },
            ),
          IconButton(
            tooltip: s.language,
            icon: Icon(
              AppLocalizations.isArabic(locale)
                  ? Icons.language
                  : Icons.translate,
            ),
            onPressed: () {
              final Locale next = AppLocalizations.isArabic(locale)
                  ? AppLocalizations.english
                  : AppLocalizations.arabic;
              ref.read(localeProvider.notifier).setLocale(next);
            },
          ),
          IconButton(
            tooltip: s.darkMode,
            icon: Icon(
              themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
            ),
            onPressed: () {
              final ThemeMode next = themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark;
              ref.read(themeModeProvider.notifier).setThemeMode(next);
            },
          ),
        ],
      ),
      body: isWide
          ? Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: railIndex,
                  onDestinationSelected: (int index) =>
                      context.go(railItems[index].path),
                  labelType: NavigationRailLabelType.all,
                  destinations: railItems
                      .map(
                        (_NavItem item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          selectedIcon: Icon(
                            item.icon,
                            color: AppColors.tealLight,
                          ),
                          label: Text(item.label(s)),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            )
          : Column(
              children: <Widget>[
                Expanded(child: child),
                NavigationBar(
                  selectedIndex: mobileIndex == -1 ? 0 : mobileIndex,
                  onDestinationSelected: (int index) =>
                      context.go(mobileItems[index].path),
                  destinations: mobileItems
                      .map(
                        (_NavItem item) => NavigationDestination(
                          icon: Icon(item.icon),
                          label: item.label(s),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
    );
  }
}
