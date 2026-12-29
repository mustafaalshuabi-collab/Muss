// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muss/presentation/features/update/update_dialog.dart';
import 'package:muss/presentation/providers/update_providers.dart';

/// Runs update checks on app launch/resume and presents the deduplicated
/// update dialog from the root navigator.
class UpdateLifecycleHost extends ConsumerStatefulWidget {
  const UpdateLifecycleHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateLifecycleHost> createState() =>
      _UpdateLifecycleHostState();
}

class _UpdateLifecycleHostState extends ConsumerState<UpdateLifecycleHost>
    with WidgetsBindingObserver {
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(updateControllerProvider.notifier).onAppLaunch());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(updateControllerProvider.notifier).onAppResume());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UpdateState>(updateControllerProvider, (
      UpdateState? previous,
      UpdateState next,
    ) {
      if (next.promptId != previous?.promptId && next.promptId > 0) {
        unawaited(_presentPrompt());
      }
    });
    return widget.child;
  }

  Future<void> _presentPrompt() async {
    if (_dialogOpen || !mounted) return;
    final BuildContext? navigatorContext = ref
        .read(updateNavigatorKeyProvider)
        .currentState
        ?.overlay
        ?.context;
    if (navigatorContext == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_presentPrompt());
      });
      return;
    }
    _dialogOpen = true;
    try {
      await showDialog<void>(
        context: navigatorContext,
        barrierDismissible: false,
        builder: (BuildContext _) => const UpdateDialog(),
      );
    } finally {
      _dialogOpen = false;
    }
  }
}
