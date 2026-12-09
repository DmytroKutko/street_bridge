import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_state.dart';
import 'package:street_bridge/features/history/presentation/widgets/match_history_card_widget.dart';
import 'package:street_bridge/features/history/presentation/widgets/match_history_status_widget.dart';

/// Displays completed (`±125`) Street Bridge match history with offline cache
/// support and Midnight Club skeleton shimmer loading.
class MatchHistoryScreen extends StatelessWidget {
  const MatchHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgRoomDeep,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                _HistoryTopBar(
                  onBack: () => context.go(AppRoutes.menu),
                  onRefresh: () =>
                      context.read<HistoryBloc>().add(const HistoryRefreshed()),
                ),
                const Expanded(child: _HistoryBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTopBar extends StatelessWidget {
  const _HistoryTopBar({required this.onBack, required this.onRefresh});

  final VoidCallback onBack;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          PixelButton(
            semanticsId: 'history_back_button',
            label: 'common.actions.back'.tr(),
            compact: true,
            height: 40,
            fontSize: 14,
            onPressed: onBack,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'history.title'.tr(),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: AppTypography.modalTitle(),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          PixelButton(
            semanticsId: 'history_refresh_button',
            label: 'common.actions.refresh'.tr(),
            compact: true,
            height: 40,
            fontSize: 14,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HistoryBloc, HistoryState>(
      builder: (context, state) {
        final isInitialLoading =
            state.status == HistoryStatus.initial ||
            (state.status == HistoryStatus.loading && state.records.isEmpty);

        if (isInitialLoading) {
          return Skeletonizer(
            effect: const ShimmerEffect(
              baseColor: AppColors.surfaceHud,
              highlightColor: AppColors.surfaceAvatarBg,
            ),
            child: _HistoryListView(records: matchHistorySkeletonRecords),
          );
        }

        if (state.status == HistoryStatus.failure && state.records.isEmpty) {
          return MatchHistoryErrorWidget(
            failure: state.failure,
            onRetry: () =>
                context.read<HistoryBloc>().add(const HistoryRefreshed()),
          );
        }

        if (state.records.isEmpty) {
          return const MatchHistoryEmptyWidget();
        }

        return RefreshIndicator(
          color: AppColors.accentNeonCyan,
          backgroundColor: AppColors.bgPanelDark,
          onRefresh: () async {
            context.read<HistoryBloc>().add(const HistoryRefreshed());
          },
          child: _HistoryListView(records: state.records),
        );
      },
    );
  }
}

class _HistoryListView extends StatelessWidget {
  const _HistoryListView({required this.records});

  final List<MatchHistoryRecord> records;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, index) => MatchHistoryCardWidget(record: records[index]),
    );
  }
}
