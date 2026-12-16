import 'package:flutter_test/flutter_test.dart';
import 'package:simplex/simplex_paging.dart';
import 'package:simplex/simplex_typedefs.dart';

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

  test(
    'cache hit: the first fetchNext reloads the first page and replaces the cached items',
    () async {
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
    },
  );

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
}
