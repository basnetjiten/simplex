import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_typedefs.dart';

/// Returns `['<tag>-p<page>']` and a next key until page 3.
PagingFetchFn<int, String> _pages(String tag, List<int> calls) =>
    (int page, String? search) async {
      calls.add(page);
      return (<String>['$tag-p$page'], page < 3 ? page + 1 : null);
    };

void main() {
  test('without cache: fetchNext loads page by page', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('plain', calls),
    );
    addTearDown(cubit.close);
    await cubit.fetchNext();
    await cubit.fetchNext();
    expect(calls, <int>[1, 2]);
    expect(cubit.state.items, <String>['plain-p1', 'plain-p2']);
  });

  test('cache hit: the first fetchNext reloads the first page and replaces the cached items', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> seed = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('old', calls),
      useCache: true,
      cacheKey: 'cache-hit',
    );
    await seed.fetchNext();
    await seed.close();

    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('new', calls),
      useCache: true,
      cacheKey: 'cache-hit',
    );
    addTearDown(cubit.close);
    expect(cubit.state.items, <String>[
      'old-p1',
    ], reason: 'cached first page is shown immediately');

    await cubit.fetchNext();
    expect(calls, <int>[1, 1]);
    expect(cubit.state.items, <String>[
      'new-p1',
    ], reason: 'fresh first page replaces the cached one');

    await cubit.fetchNext();
    expect(calls, <int>[1, 1, 2]);
    expect(cubit.state.items, <String>['new-p1', 'new-p2']);
  });

  test('cacheKey keeps two lists of the same type apart', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> a = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('a', calls),
      useCache: true,
      cacheKey: 'list-a',
    );
    await a.fetchNext();
    await a.close();

    final PagingCubit<int, String> b = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('b', calls),
      useCache: true,
      cacheKey: 'list-b',
    );
    addTearDown(b.close);
    expect(b.state.items, isEmpty);
  });

  test('an empty page with a next key moves on to the next page', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: (int page, String? search) async {
        calls.add(page);
        return (page == 1 ? <String>[] : <String>['p$page'], page + 1);
      },
    );
    addTearDown(cubit.close);
    await cubit.fetchNext();
    await cubit.fetchNext();
    expect(calls, <int>[1, 2]);
    expect(cubit.state.items, <String>['p2']);
  });

  test('an item added before the first load does not block it', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('live', calls),
    );
    addTearDown(cubit.close);
    cubit.prependItem('early');
    await cubit.fetchNext();
    expect(calls, <int>[1]);
    expect(cubit.state.items, <String>['live-p1']);
  });

  test('calls after close do nothing', () async {
    final List<int> calls = <int>[];
    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 1,
      fetchFn: _pages('closed', calls),
    );
    await cubit.close();
    await cubit.fetchNext();
    await cubit.refresh();
    await cubit.changeSearch('q');
    expect(calls, isEmpty);
  });

  test('itemId drops the rows a live item pushed onto the next page', () async {
    List<String> server = <String>['a', 'b', 'c', 'd'];
    final PagingCubit<int, String> cubit = PagingCubit<int, String>(
      initialKey: 0,
      itemId: (String item) => item,
      fetchFn: (int page, String? search) async {
        final List<String> items = server.skip(page * 2).take(2).toList();
        return (items, items.length == 2 ? page + 1 : null);
      },
    );
    addTearDown(cubit.close);
    await cubit.fetchNext();

    server = <String>['live', ...server];
    cubit.prependItem('live');
    await cubit.fetchNext();
    await cubit.fetchNext();
    expect(cubit.state.items, <String>['live', 'a', 'b', 'c', 'd']);
  });

  group('cached first page', () {
    PagingCubit<int, String> cached(String key) => PagingCubit<int, String>(
      initialKey: 1,
      useCache: true,
      cacheKey: key,
      fetchFn: (int page, String? search) async =>
          (<String>['${search ?? 'all'}-a', '${search ?? 'all'}-b'], null),
    );
    String id(String item) => item;

    test('follows item changes, so a reopened list is not stale', () async {
      final PagingCubit<int, String> first = cached('mutations');
      await first.fetchNext();
      first
        ..deleteItem(id: 'all-a', getId: id)
        ..updateItem(id: 'all-b', updatedItem: 'edited', getId: id)
        ..prependItem('new');
      await first.close();

      final PagingCubit<int, String> reopened = cached('mutations');
      addTearDown(reopened.close);
      expect(reopened.state.items, <String>['new', 'edited']);
    });

    test('follows an item change made while searching', () async {
      final PagingCubit<int, String> first = cached('search-mutation');
      await first.fetchNext();
      await first.changeSearch('q');
      first.updateItem(id: 'all-b', updatedItem: 'edited', getId: id);
      expect(first.state.items, <String>['q-a', 'q-b']);
      await first.close();

      final PagingCubit<int, String> reopened = cached('search-mutation');
      addTearDown(reopened.close);
      expect(reopened.state.items, <String>['all-a', 'edited']);
    });

    test('is shown at once when the search is cleared', () async {
      final PagingCubit<int, String> cubit = cached('clear-search');
      addTearDown(cubit.close);
      await cubit.fetchNext();
      await cubit.changeSearch('q');
      expect(cubit.state.items, <String>['q-a', 'q-b']);

      final Future<void> cleared = cubit.changeSearch('');
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.items, <String>['all-a', 'all-b']);
      await cleared;
    });
  });
}
