import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/src/settings/saved_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the user has gone past Welcome. Saved on the device once they
/// start, so deleting every Book later leads to the empty Book list, not back
/// to Welcome.
class HasStartedNotifier extends Notifier<bool> {
  HasStartedNotifier([this._initial = false]);

  final bool _initial;

  @override
  bool build() {
    if (!_initial) {
      // A share from another app runs beside the app's own screens and may
      // finish Welcome there; the app sees it when it comes back.
      final lifecycle = AppLifecycleListener(
        onResume: () => unawaited(_reread()),
      );
      ref.onDispose(lifecycle.dispose);
    }
    return _initial;
  }

  void markStarted() {
    state = true;
    savePreference(ref, saveHasStarted);
  }

  Future<void> _reread() async {
    if (state) return;
    final preferences = ref.read(preferencesProvider);
    if (preferences == null) return;
    final started = await readHasStarted(preferences);
    if (ref.mounted && started == true) state = true;
  }
}

final hasStartedProvider = NotifierProvider<HasStartedNotifier, bool>(
  HasStartedNotifier.new,
);
