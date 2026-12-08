import 'package:equatable/equatable.dart';

/// Events processed by `HistoryBloc`.
sealed class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => const [];
}

/// Triggers the initial load of completed (`±125`) match history records.
final class HistoryLoaded extends HistoryEvent {
  const HistoryLoaded();
}

/// Triggers a manual refresh of completed match history records.
final class HistoryRefreshed extends HistoryEvent {
  const HistoryRefreshed();
}
