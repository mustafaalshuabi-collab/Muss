// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/errors/failures.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/money/money.dart';
import 'package:muss/core/security/password_hasher.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/features/dashboard/dashboard_workflows.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

final employeesProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'employees',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
});

final costCentersProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'cost_centers',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'code ASC',
  );
});

final directoryBranchesProvider = FutureProvider<List<Map<String, Object?>>>((
  ref,
) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <Map<String, Object?>>[];
  return storage.query(
    'branches',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
});

final usersListProvider = FutureProvider<List<AppUser>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  ref.watch(dataRevisionProvider);
  if (org == null) return const <AppUser>[];
  final List<Map<String, Object?>> rows = await storage.query(
    'users',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'display_name ASC',
  );
  return rows.map(AppUser.fromMap).toList(growable: false);
});

Future<void> _refreshData(WidgetRef ref) async {
  ref.read(dataRevisionProvider.notifier).bump();
  ref.invalidate(branchesProvider);
}

class EmployeesScreen extends ConsumerWidget {
  const EmployeesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final String locale =
        AppLocalizations.isArabic(Localizations.localeOf(context))
        ? 'ar'
        : 'en';
    final AsyncValue<List<Map<String, Object?>>> employees = ref.watch(
      employeesProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: employees,
      onRetry: () => ref.invalidate(employeesProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) =>
          ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.employees,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _addEmployee(context, ref),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: Text(s.addEmployee),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: data.isEmpty
                    ? EmptyState(title: s.noEmployees, message: s.noDataHint)
                    : Column(
                        children: data.map((Map<String, Object?> row) {
                          final String code = (row['code'] as String?) ?? '';
                          final String department =
                              (row['department'] as String?) ?? '';
                          final Money? salary = Money.tryParse(
                            row['basic_salary'] as String?,
                            (row['currency'] as String?) ?? 'SAR',
                          );
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.badge_outlined),
                            title: Text((row['name'] as String?) ?? ''),
                            subtitle: Text(
                              <String>[
                                if (code.isNotEmpty) code,
                                if (department.isNotEmpty) department,
                                if ((row['email'] as String?)?.isNotEmpty ??
                                    false)
                                  row['email'] as String,
                              ].join(' · '),
                            ),
                            trailing: salary == null
                                ? null
                                : MoneyText(amount: salary, locale: locale),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
    );
  }

  static Future<void> _addEmployee(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.payrollManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController code = TextEditingController();
    final TextEditingController name = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController phone = TextEditingController();
    final TextEditingController department = TextEditingController();
    final TextEditingController salary = TextEditingController(text: '0.00');
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.addEmployee),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: code,
                      decoration: InputDecoration(labelText: s.employeeCode),
                      autofocus: true,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: name,
                      decoration: InputDecoration(labelText: s.employeeName),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: department,
                      decoration: InputDecoration(labelText: s.department),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: email,
                      decoration: InputDecoration(labelText: s.email),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phone,
                      decoration: InputDecoration(labelText: s.phone),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: salary,
                      decoration: InputDecoration(labelText: s.basicSalary),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    if (code.text.trim().isEmpty || name.text.trim().isEmpty) {
      showFailure(context, Exception(s.requiredField));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Money? parsed = Money.tryParse(
        salary.text.trim(),
        org.functionalCurrency,
      );
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('employees', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'code': code.text.trim(),
          'name': name.text.trim(),
          'email': email.text.trim(),
          'phone': phone.text.trim(),
          'department': department.text.trim(),
          'basic_salary': parsed?.toString(),
          'currency': org.functionalCurrency,
          'hire_date': DateTime.now().toIso8601String().substring(0, 10),
          'is_active': 1,
        });
      });
      if (!context.mounted) return;
      await _refreshData(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.saveSuccess)));
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class CostCentersScreen extends ConsumerWidget {
  const CostCentersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> centers = ref.watch(
      costCentersProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: centers,
      onRetry: () => ref.invalidate(costCentersProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) =>
          ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.costCenters,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _addCostCenter(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(s.addCostCenter),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: data.isEmpty
                    ? EmptyState(title: s.noCostCenters, message: s.noDataHint)
                    : Column(
                        children: data
                            .map(
                              (Map<String, Object?> row) => ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.center_focus_strong_outlined,
                                ),
                                title: Text((row['name'] as String?) ?? ''),
                                subtitle: Text((row['code'] as String?) ?? ''),
                                trailing: ((row['is_active'] as int?) ?? 1) != 0
                                    ? null
                                    : Text(s.inactive),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
    );
  }

  static Future<void> _addCostCenter(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.accountManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController code = TextEditingController();
    final TextEditingController name = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.addCostCenter),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.costCenterCode),
                  autofocus: true,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.costCenterName),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    if (code.text.trim().isEmpty || name.text.trim().isEmpty) {
      showFailure(context, Exception(s.requiredField));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('cost_centers', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'code': code.text.trim(),
          'name': name.text.trim(),
          'is_active': 1,
        });
      });
      if (!context.mounted) return;
      await _refreshData(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.saveSuccess)));
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class BranchesScreen extends ConsumerWidget {
  const BranchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Map<String, Object?>>> branches = ref.watch(
      directoryBranchesProvider,
    );
    return AsyncView<List<Map<String, Object?>>>(
      value: branches,
      onRetry: () => ref.invalidate(directoryBranchesProvider),
      builder: (BuildContext context, List<Map<String, Object?>> data) =>
          ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.branches,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _addBranch(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(s.addBranch),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: data.isEmpty
                    ? EmptyState(title: s.noBranches, message: s.noDataHint)
                    : Column(
                        children: data
                            .map(
                              (Map<String, Object?> row) => ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.account_tree_outlined,
                                ),
                                title: Text((row['name'] as String?) ?? ''),
                                subtitle: Text((row['code'] as String?) ?? ''),
                                trailing: ((row['is_active'] as int?) ?? 1) != 0
                                    ? null
                                    : Text(s.inactive),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ],
          ),
    );
  }

  static Future<void> _addBranch(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController code = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: Text(s.addBranch),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: s.branchName),
                  autofocus: true,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: code,
                  decoration: InputDecoration(labelText: s.branchCode),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(s.save),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    if (name.text.trim().isEmpty) {
      showFailure(context, Exception(s.requiredField));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('branches', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'name': name.text.trim(),
          'code': code.text.trim(),
          'is_active': 1,
        });
      });
      if (!context.mounted) return;
      await _refreshData(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.branchSaved)));
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class UsersPermissionsScreen extends ConsumerWidget {
  const UsersPermissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<AppUser>> users = ref.watch(usersListProvider);
    return AsyncView<List<AppUser>>(
      value: users,
      onRetry: () => ref.invalidate(usersListProvider),
      builder: (BuildContext context, List<AppUser> data) => ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  s.usersPermissions,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _addUser(context, ref),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(s.addUser),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: data.isEmpty
                ? EmptyState(title: s.noUsers, message: s.noDataHint)
                : Column(
                    children: data
                        .map(
                          (AppUser user) => ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                user.displayName.trim().isEmpty
                                    ? '?'
                                    : user.displayName.trim().substring(0, 1),
                              ),
                            ),
                            title: Text(user.displayName),
                            subtitle: Text(
                              '${user.email} · ${user.role.name}\n'
                              '${s.permissions}: ${user.permissions.length}',
                            ),
                            isThreeLine: true,
                            trailing: Text(
                              user.isActive ? s.active : s.inactive,
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  static Future<void> _addUser(BuildContext context, WidgetRef ref) async {
    final AppStrings s = AppLocalizations.of(context);
    if (!ensurePermission(context, ref, Permissions.settingsManage)) return;
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    final TextEditingController name = TextEditingController();
    final TextEditingController email = TextEditingController();
    final TextEditingController password = TextEditingController();
    AppRole role = AppRole.accountant;
    final List<AppRole> roles = AppRole.values
        .where((AppRole r) => r != AppRole.custom)
        .toList();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.addUser),
                  content: SizedBox(
                    width: 420,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          TextField(
                            controller: name,
                            decoration: InputDecoration(labelText: s.userName),
                            autofocus: true,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: email,
                            decoration: InputDecoration(labelText: s.email),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: password,
                            decoration: InputDecoration(labelText: s.password),
                            obscureText: true,
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<AppRole>(
                            initialValue: role,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: s.role),
                            items: roles
                                .map(
                                  (AppRole r) => DropdownMenuItem<AppRole>(
                                    value: r,
                                    child: Text(r.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (AppRole? value) =>
                                setDialogState(() => role = value ?? role),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(s.save),
                    ),
                  ],
                ),
          ),
        ) ??
        false;
    if (!ok || !context.mounted) return;
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      showFailure(context, ValidationFailure(s.invalidValue));
      return;
    }
    try {
      final Storage storage = await ref.read(storageProvider.future);
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('users', <String, Object?>{
          'id': const IdGenerator().newId(),
          'organization_id': org.id,
          'email': email.text.trim().toLowerCase(),
          'display_name': name.text.trim(),
          'role': role.name,
          'permissions_json': '[]',
          'password_hash': PasswordHasher.hash(password.text),
          'is_active': 1,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      });
      if (!context.mounted) return;
      await _refreshData(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.userSaved)));
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}

class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings s = AppLocalizations.of(context);
    final List<(IconData, String, String)> items = <(IconData, String, String)>[
      (
        Icons.rocket_launch_outlined,
        s.helpGettingStarted,
        s.helpGettingStartedBody,
      ),
      (Icons.menu_book_outlined, s.helpAccounting, s.helpAccountingBody),
      (Icons.cloud_off_outlined, s.helpOffline, s.helpOfflineBody),
      (Icons.support_agent_outlined, s.helpContact, s.helpContactBody),
    ];
    return ListView(
      padding: const EdgeInsets.all(18),
      children: <Widget>[
        Text(s.helpSupport, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(s.helpIntro, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 14),
        SectionCard(
          title: s.aboutApp,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    'assets/images/muss_logo.png',
                    width: 72,
                    height: 72,
                    fit: BoxFit.contain,
                    semanticLabel: s.appName,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.appName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                s.tagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...items.map(
          ((IconData, String, String) item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SectionCard(
              title: item.$2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(item.$1, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.$3)),
                ],
              ),
            ),
          ),
        ),
        SectionCard(
          title: s.helpFaq,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                s.securityNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(s.offlineDataLocal),
            ],
          ),
        ),
      ],
    );
  }
}
