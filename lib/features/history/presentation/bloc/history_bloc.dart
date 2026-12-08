import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/history/domain/usecases/get_match_history_use_case.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_state.dart';

/// Manages loading and refreshing completed (`±125`) match history records.
@injectable
final class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  HistoryBloc(this._getMatchHistory) : super(const HistoryState()) {
    on<HistoryLoaded>(_onFetchHistory, transformer: restartable());
    on<HistoryRefreshed>(_onFetchHistory, transformer: restartable());
  }

  final GetMatchHistoryUseCase _getMatchHistory;

  Future<void> _onFetchHistory(
    HistoryEvent event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(status: HistoryStatus.loading, failure: null));

    final result = await _getMatchHistory(const NoParams());
    result.fold(
      (failure) =>
          emit(state.copyWith(status: HistoryStatus.failure, failure: failure)),
      (records) => emit(
        state.copyWith(
          status: HistoryStatus.success,
          records: records,
          failure: null,
        ),
      ),
    );
  }
}
