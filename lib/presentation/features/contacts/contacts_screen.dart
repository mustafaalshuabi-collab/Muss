// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/core/utils/id.dart';
import 'package:muss/domain/entities/commerce.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';
import 'package:muss/presentation/widgets/ui_kit.dart';

final _contactsProvider = FutureProvider<List<Contact>>((ref) async {
  final Storage storage = await ref.watch(storageProvider.future);
  final Organization? org = await ref.watch(activeOrganizationProvider.future);
  if (org == null) return const <Contact>[];
  final List<Map<String, Object?>> rows = await storage.query(
    'contacts',
    where: 'organization_id = ?',
    whereArgs: <Object?>[org.id],
    orderBy: 'name ASC',
  );
  return rows.map(Contact.fromMap).toList(growable: false);
});

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key, this.kindFilter});

  final ContactKind? kindFilter;

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final AsyncValue<List<Contact>> contacts = ref.watch(_contactsProvider);
    return AsyncView<List<Contact>>(
      value: contacts,
      onRetry: () => ref.invalidate(_contactsProvider),
      builder: (BuildContext context, List<Contact> data) {
        final String query = _search.text.trim().toLowerCase();
        final List<Contact> filtered = data
            .where(
              (Contact c) =>
                  (widget.kindFilter == null || c.kind == widget.kindFilter) &&
                  (query.isEmpty ||
                      c.name.toLowerCase().contains(query) ||
                      c.code.toLowerCase().contains(query) ||
                      c.phone.contains(query)),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: <Widget>[
            Text(
              widget.kindFilter == ContactKind.supplier
                  ? s.suppliers
                  : widget.kindFilter == ContactKind.customer
                  ? s.customers
                  : s.contacts,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: s.search,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: () => _addContact(context),
                  icon: const Icon(Icons.add),
                  label: Text(s.add),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Card(
                child: EmptyState(title: s.noDataYet, message: s.noDataHint),
              )
            else
              Card(
                child: Column(
                  children: filtered
                      .map(
                        (Contact c) => ListTile(
                          leading: Icon(
                            c.kind == ContactKind.customer
                                ? Icons.person_outline
                                : Icons.local_shipping_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(c.name),
                          subtitle: Text(
                            '${c.kind == ContactKind.customer ? s.customer : s.supplier}'
                            '${c.code.isEmpty ? '' : ' · ${c.code}'}'
                            '${c.phone.isEmpty ? '' : ' · ${c.phone}'}',
                          ),
                          trailing: Text(c.currency),
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _addContact(BuildContext context) async {
    final AppStrings s = AppLocalizations.of(context);
    final Organization? org = await ref.read(activeOrganizationProvider.future);
    if (org == null || !context.mounted) return;
    ContactKind kind = widget.kindFilter ?? ContactKind.customer;
    final TextEditingController name = TextEditingController();
    final TextEditingController code = TextEditingController();
    final TextEditingController phone = TextEditingController();
    final TextEditingController email = TextEditingController();
    final bool ok =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => StatefulBuilder(
            builder: (BuildContext ctx, StateSetter setDialogState) =>
                AlertDialog(
                  title: Text(s.contacts),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (widget.kindFilter == null) ...<Widget>[
                          SegmentedButton<ContactKind>(
                            segments: <ButtonSegment<ContactKind>>[
                              ButtonSegment<ContactKind>(
                                value: ContactKind.customer,
                                label: Text(s.customer),
                              ),
                              ButtonSegment<ContactKind>(
                                value: ContactKind.supplier,
                                label: Text(s.supplier),
                              ),
                            ],
                            selected: <ContactKind>{kind},
                            onSelectionChanged: (Set<ContactKind> v) =>
                                setDialogState(() => kind = v.first),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: name,
                          decoration: InputDecoration(labelText: s.name),
                          autofocus: true,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: code,
                          decoration: InputDecoration(labelText: s.code),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: phone,
                          decoration: InputDecoration(labelText: s.phone),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: email,
                          decoration: InputDecoration(labelText: s.currentUser),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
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
    if (!ok || !context.mounted || name.text.trim().isEmpty) return;
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Contact contact = Contact(
        id: const IdGenerator().newId(),
        organizationId: org.id,
        kind: kind,
        name: name.text.trim(),
        code: code.text.trim(),
        phone: phone.text.trim(),
        email: email.text.trim(),
        currency: org.functionalCurrency,
      );
      await storage.transaction((StorageExecutor tx) async {
        await tx.insert('contacts', contact.toMap());
      });
      if (context.mounted) {
        ref.invalidate(_contactsProvider);
        ref.read(dataRevisionProvider.notifier).bump();
      }
    } catch (error) {
      if (context.mounted) showFailure(context, error);
    }
  }
}
