// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/core/l10n/app_localizations.dart';
import 'package:muss/core/storage/storage.dart';
import 'package:muss/domain/entities/organization.dart';
import 'package:muss/presentation/providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppStrings s = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final Storage storage = await ref.read(storageProvider.future);
      final Organization? org = await ref.read(
        activeOrganizationProvider.future,
      );
      if (org == null) {
        setState(() => _busy = false);
        return;
      }
      final AppUser? user = await ref
          .read(localAuthServiceProvider)
          .signIn(
            storage,
            organizationId: org.id,
            email: _email.text,
            password: _password.text,
          );
      if (!mounted) return;
      if (user == null) {
        setState(() {
          _busy = false;
          _error = s.invalidCredentials;
        });
        return;
      }
      ref.read(currentUserProvider.notifier).setUser(user);
      ref.invalidate(authGateProvider);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<Organization?> org = ref.watch(activeOrganizationProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/images/muss_logo.png',
                          width: 84,
                          height: 84,
                          fit: BoxFit.contain,
                          semanticLabel: s.appName,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.appName,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.tagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),
                      org.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (Object error, StackTrace _) =>
                            Text('$error', textAlign: TextAlign.center),
                        data: (Organization? o) => Text(
                          o?.name ?? '',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.loginHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _email,
                        decoration: InputDecoration(labelText: s.email),
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const <String>[AutofillHints.email],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        decoration: InputDecoration(labelText: s.password),
                        obscureText: true,
                        autofillHints: const <String>[AutofillHints.password],
                        onSubmitted: (_) {
                          if (!_busy) {
                            _submit();
                          }
                        },
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: _busy ? null : _submit,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(s.signIn),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
