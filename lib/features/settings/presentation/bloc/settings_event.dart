import 'package:equatable/equatable.dart';

/// Events processed by `SettingsBloc`.
sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => const [];
}

/// Begins observing persisted settings reactively.
final class WatchSettingsStarted extends SettingsEvent {
  const WatchSettingsStarted();
}

/// Persists a new Sound Effects (SFX) enabled state.
final class ToggleSfxRequested extends SettingsEvent {
  const ToggleSfxRequested({required this.enabled});

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}
