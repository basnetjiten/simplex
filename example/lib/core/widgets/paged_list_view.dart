import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simplex_flutter/simplex_paging.dart';

/// Shows the list of the nearest `PagingCubit<K, T>`, for any page.
///
/// The last row loads the next page when it is built, so this also works when
/// the first page doesn't fill the screen. After an error it waits for a tap
/// instead of retrying on every scroll.
class PagedListView<K, T> extends StatelessWidget {
  const PagedListView({
    required this.itemBuilder,
    this.emptyText = 'Nothing here yet.',
    super.key,
  });

  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final PagingCubit<K, T> paging = context.read<PagingCubit<K, T>>();

    return BlocBuilder<PagingCubit<K, T>, PagingState<K, T>>(
      builder: (BuildContext context, PagingState<K, T> state) {
        final List<T> items = state.items;
        if (items.isEmpty && state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        return RefreshIndicator(
          onRefresh: paging.refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            itemCount: items.length + 1,
            itemBuilder: (BuildContext context, int index) =>
                index < items.length
                ? itemBuilder(context, items[index])
                : _buildLastRow(paging, state),
          ),
        );
      },
    );
  }

  Widget _buildLastRow(PagingCubit<K, T> paging, PagingState<K, T> state) {
    final Widget child;
    if (state.error != null) {
      child = Column(
        children: <Widget>[
          Text('${state.error}', textAlign: TextAlign.center),
          TextButton(
            onPressed: state.hasNextPage ? paging.fetchNext : paging.refresh,
            child: const Text('Retry'),
          ),
        ],
      );
    } else if (state.hasNextPage) {
      if (!state.isLoading) {
        // fetchNext emits a state, which isn't allowed during a build.
        WidgetsBinding.instance.addPostFrameCallback((_) => paging.fetchNext());
      }
      child = const CircularProgressIndicator();
    } else if (state.items.isEmpty) {
      child = Text(emptyText);
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(child: child),
    );
  }
}
