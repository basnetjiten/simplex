# Pagination

`PagingCubit<K, T>` loads pages of `T` by a key `K`: a page number, an offset or a cursor. The
[README](../README.md#pagination) shows how to create one.

## A list widget for every page

Write the list once and use it for every `PagingCubit`. The last row loads the next page when it is
built, so this also works when the first page doesn't fill the screen. After an error it waits for a
tap, instead of retrying on every scroll.

```dart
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
```

## Sharing a list between pages

Create one `PagingCubit` per list, not one for the whole app. The items, the search and the next key
belong to one list, so two lists on the same cubit would overwrite each other.

To use the *same* list on another page, pass the cubit on. When the detail page updates or deletes
the item, the list is already correct when the user goes back:

```dart
void openTodo(BuildContext context, Todo todo) {
  final PagingCubit<int, Todo> paging = context.read<PagingCubit<int, Todo>>();

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<PagingCubit<int, Todo>>.value(
        value: paging,
        child: TodoDetailPage(todo: todo),
      ),
    ),
  );
}
```

`BlocProvider.value` doesn't close the cubit. The page that created it does.

## Caching

With `useCache: true`, the first page is kept in memory. A list that is opened again, or whose search
is cleared, shows that page at once while a fresh one loads.

- `prependItem`, `updateItem` and `deleteItem` change the cached page too.
- Later pages and search results aren't cached. The cache is empty after an app restart.
- The cache key is the cubit's type by default. Set `cacheKey` when two lists have the same type.
- Call `CubitCacheStoreHelper.clearAll()` on sign-out, so that the next user doesn't see the previous
  user's items.

## Filters

Use one cubit, and one `cacheKey`, per filter. The `key` makes `BlocProvider` create a new cubit when
the filter changes:

```dart
class FilteredTodos extends StatelessWidget {
  const FilteredTodos({required this.repository, required this.completed, super.key});

  final FilteredTodoRepository repository;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagingCubit<int, Todo>>(
      key: ValueKey<bool>(completed),
      create: (_) => PagingCubit<int, Todo>(
        initialKey: 1,
        useCache: true,
        cacheKey: 'todos-$completed',
        fetchFn: (int page, String? search) => repository.fetchPage(page, completed: completed),
      )..fetchNext(),
      child: PagedListView<int, Todo>(
        itemBuilder: (_, Todo todo) => ListTile(title: Text(todo.title)),
      ),
    );
  }
}
```

## Cursors

Use the cursor type as `K`. The first key can't be `null`, so use an empty string for the first page:

```dart
PagingCubit<String, Message> createMessagesPaging(MessageRemoteSource source) =>
    PagingCubit<String, Message>(
      initialKey: '',
      fetchFn: (String cursor, String? search) async {
        final MessagePage page = await source.getMessages(after: cursor.isEmpty ? null : cursor);
        return (page.messages, page.nextCursor); // null after the last page.
      },
    );
```

## Servers that return `hasNext`

When the repository returns a `PaginatedResponse<T>`, `handlePagingCall` turns it into the items and
the next page number. It is a method of `SimplexCubit` and `SimplexBloc`, so a feature cubit can
supply the pages:

```dart
class TodoFeedCubit extends SimplexCubit<BlocStatus> {
  TodoFeedCubit(this._repository) : super(const BlocStatus.initial());

  final TodoPageRepository _repository;

  // Pass this as the PagingCubit's fetchFn.
  Future<(List<Todo>, int?)> fetchPage(int page, String? search) =>
      handlePagingCall<Todo, PaginatedResponse<Todo>>(
        page: page,
        call: _repository.getPage(page: page, search: search),
      );
}
```

It throws an `Exception` with the error message, so `state.error` prints as `Exception: <message>`.

## Reference

| `PagingCubit` | What it does |
|---|---|
| `fetchNext()` | Loads the first page, then the next one on each call. Does nothing while loading or after the last page |
| `refresh()` | Reloads the first page and replaces the list |
| `changeSearch(String? query)` | Drops the request in flight and loads the first page for the new query |
| `cancel()` | Ignores the result of the request in flight |
| `prependItem`, `appendItem`, `updateItem`, `deleteItem` | Change the list without a request |

| `PagingState` | Meaning |
|---|---|
| `items` | Every item loaded so far |
| `isLoading` | A page is loading |
| `hasNextPage` | There may be another page |
| `error` | What `fetchFn` threw last. Cleared by the next fetch, and the loaded items stay |
| `search` | The current search query |
