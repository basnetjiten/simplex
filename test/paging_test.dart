import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:simplex/simplex_helpers.dart';
import 'package:simplex/simplex_paging.dart';

class _Item {
  const _Item(this.id, this.name);

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is _Item && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => '$id:$name';
}

/// A fetch function whose pages the test completes by hand.
class _ManualFetch {
  final List<(int, String?)> calls = <(int, String?)>[];
  final List<Completer<(List<String>, int?)>> pending =
      <Completer<(List<String>, int?)>>[];

  Future<(List<String>, int?)> call(int page, String? search) {
    calls.add((page, search));
    final Completer<(List<String>, int?)> completer =
        Completer<(List<String>, int?)>();
    pending.add(completer);
    return completer.future;
  }
}

/// Pages 1..[last], each with one item `'<search>-p<page>'`.
Future<(List<String>, int?)> Function(int, String?) _pages({int last = 3}) =>
    (int page, String? search) async =>
        (<String>['${search ?? 'all'}-p$page'], page < last ? page + 1 : null);

void main() {
  tearDown(CubitCacheStoreHelper.clearAll);

  group('PagingCubit', () {
    test('starts empty with a next page and no load', () {
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: _pages(),
      );
      addTearDown(cubit.close);
      expect(cubit.state, const PagingState<int, String>(initialKey: 1));
      expect(cubit.isFirstLoad, isTrue);
      expect(cubit.isSearchActive, isFalse);
    });

    test('stops at the last page', () async {
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: _pages(last: 2),
      );
      addTearDown(cubit.close);

      await cubit.fetchNext();
      await cubit.fetchNext();
      expect(cubit.state.hasNextPage, isFalse);
      expect(cubit.state.nextKey, isNull);

      await cubit.fetchNext();
      expect(cubit.state.items, <String>[
        'all-p1',
        'all-p2',
      ], reason: 'no fetch after the last page');
    });

    test('ignores fetchNext while a page is loading', () async {
      final _ManualFetch fetch = _ManualFetch();
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: fetch.call,
      );
      addTearDown(cubit.close);

      final Future<void> first = cubit.fetchNext();
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.cancelToken, isNotNull);
      await cubit.fetchNext();
      expect(fetch.calls, hasLength(1));

      fetch.pending.single.complete((<String>['a'], 2));
      await first;
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.cancelToken, isNull);
      expect(cubit.state.items, <String>['a']);
    });

    test(
      'keeps the error and the loaded items when a page fails, and retries the same page',
      () async {
        int attempts = 0;
        final PagingCubit<int, String> cubit = PagingCubit<int, String>(
          initialKey: 1,
          fetchFn: (int page, String? search) async {
            if (page == 2 && attempts++ == 0) {
              throw StateError('offline');
            }
            return (<String>['p$page'], page + 1);
          },
        );
        addTearDown(cubit.close);

        await cubit.fetchNext();
        await cubit.fetchNext();
        expect(cubit.state.error, isA<StateError>());
        expect(cubit.state.isLoading, isFalse);
        expect(cubit.state.items, <String>['p1']);

        await cubit.fetchNext();
        expect(cubit.state.error, isNull);
        expect(cubit.state.items, <String>['p1', 'p2']);
      },
    );

    test(
      'refresh reloads from the initial key and replaces the items',
      () async {
        final PagingCubit<int, String> cubit = PagingCubit<int, String>(
          initialKey: 1,
          fetchFn: _pages(last: 2),
        );
        addTearDown(cubit.close);
        await cubit.fetchNext();
        await cubit.fetchNext();

        await cubit.refresh();
        expect(cubit.state.items, <String>['all-p1']);
        expect(cubit.state.nextKey, 2);
        expect(cubit.state.hasNextPage, isTrue);
      },
    );

    test(
      'changeSearch resets the list and loads the first page for the query',
      () async {
        final List<(int, String?)> calls = <(int, String?)>[];
        final PagingCubit<int, String> cubit = PagingCubit<int, String>(
          initialKey: 1,
          fetchFn: (int page, String? search) {
            calls.add((page, search));
            return _pages()(page, search);
          },
        );
        addTearDown(cubit.close);
        await cubit.fetchNext();
        await cubit.fetchNext();

        await cubit.changeSearch('shoe');
        expect(cubit.isSearchActive, isTrue);
        expect(cubit.state.search, 'shoe');
        expect(cubit.state.items, <String>['shoe-p1']);
        expect(calls.last, (1, 'shoe'));

        await cubit.changeSearch('');
        expect(cubit.isSearchActive, isFalse);
      },
    );

    test('changeSearch drops the result of the request it replaced', () async {
      final _ManualFetch fetch = _ManualFetch();
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: fetch.call,
      );
      addTearDown(cubit.close);

      final Future<void> stale = cubit.fetchNext();
      final Future<void> fresh = cubit.changeSearch('new');
      fetch.pending[1].complete((<String>['new'], null));
      await fresh;
      fetch.pending[0].complete((<String>['stale'], 2));
      await stale;

      expect(cubit.state.items, <String>['new']);
      expect(cubit.state.search, 'new');
    });

    test(
      'cancel drops the in-flight result and clears the loading flag',
      () async {
        final _ManualFetch fetch = _ManualFetch();
        final PagingCubit<int, String> cubit = PagingCubit<int, String>(
          initialKey: 1,
          fetchFn: fetch.call,
        );
        addTearDown(cubit.close);

        final Future<void> pending = cubit.fetchNext();
        final PagingCancelToken token = cubit.state.cancelToken!;
        cubit.cancel();
        expect(token.isCancelled, isTrue);
        expect(cubit.state.isLoading, isFalse);

        fetch.pending.single.complete((<String>['late'], 2));
        await pending;
        expect(cubit.state.items, isEmpty);
      },
    );

    test('a failure after cancel is dropped too', () async {
      final _ManualFetch fetch = _ManualFetch();
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: fetch.call,
      );
      addTearDown(cubit.close);

      final Future<void> pending = cubit.fetchNext();
      cubit.cancel();
      fetch.pending.single.completeError(StateError('late'));
      await pending;
      expect(cubit.state.error, isNull);
    });

    test(
      'close cancels the in-flight request without emitting after close',
      () async {
        final _ManualFetch fetch = _ManualFetch();
        final PagingCubit<int, String> cubit = PagingCubit<int, String>(
          initialKey: 1,
          fetchFn: fetch.call,
        );

        final Future<void> pending = cubit.fetchNext();
        final PagingCancelToken token = cubit.state.cancelToken!;
        await cubit.close();
        expect(token.isCancelled, isTrue);

        fetch.pending.single.complete((<String>['late'], 2));
        await expectLater(pending, completes);
      },
    );

    test('does not cache a search result', () async {
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: _pages(),
        useCache: true,
        cacheKey: 'search',
      );
      await cubit.changeSearch('q');
      await cubit.close();

      expect(CubitCacheStoreHelper.get<List<String>>('search'), isNull);
    });

    test('caches only the first page', () async {
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: _pages(),
        useCache: true,
        cacheKey: 'first',
      );
      await cubit.fetchNext();
      await cubit.fetchNext();
      await cubit.close();

      expect(CubitCacheStoreHelper.get<List<String>>('first'), <String>[
        'all-p1',
      ]);
    });

    test('the default cache key is the runtime type', () {
      final PagingCubit<int, String> cubit = PagingCubit<int, String>(
        initialKey: 1,
        fetchFn: _pages(),
      );
      addTearDown(cubit.close);
      expect(cubit.cacheKey, '${cubit.runtimeType}Data');
    });

    group('item helpers', () {
      String id(_Item item) => item.id;

      Future<PagingCubit<int, _Item>> loaded() async {
        final PagingCubit<int, _Item> cubit = PagingCubit<int, _Item>(
          initialKey: 1,
          fetchFn: (int page, String? search) async =>
              (<_Item>[const _Item('1', 'one'), const _Item('2', 'two')], null),
        );
        addTearDown(cubit.close);
        await cubit.fetchNext();
        return cubit;
      }

      test('prependItem and appendItem', () async {
        final PagingCubit<int, _Item> cubit = await loaded();
        cubit
          ..prependItem(const _Item('0', 'zero'))
          ..appendItem(const _Item('3', 'three'));
        expect(cubit.state.items.map(id), <String>['0', '1', '2', '3']);
      });

      test('deleteItem removes the matching item', () async {
        final PagingCubit<int, _Item> cubit = await loaded();
        cubit.deleteItem(id: '1', getId: id);
        expect(cubit.state.items, <_Item>[const _Item('2', 'two')]);
      });

      test(
        'updateItem replaces the matching item and ignores unknown ids',
        () async {
          final PagingCubit<int, _Item> cubit = await loaded();
          cubit.updateItem(
            id: '2',
            updatedItem: const _Item('2', 'TWO'),
            getId: id,
          );
          expect(cubit.state.items, <_Item>[
            const _Item('1', 'one'),
            const _Item('2', 'TWO'),
          ]);

          final PagingState<int, _Item> before = cubit.state;
          cubit.updateItem(
            id: '9',
            updatedItem: const _Item('9', 'nine'),
            getId: id,
          );
          expect(cubit.state, same(before));
        },
      );

      test('updateItem on an empty list does nothing', () {
        final PagingCubit<int, _Item> cubit = PagingCubit<int, _Item>(
          initialKey: 1,
          fetchFn: (int page, String? search) async => (<_Item>[], null),
        );
        addTearDown(cubit.close);
        cubit.updateItem(
          id: '1',
          updatedItem: const _Item('1', 'x'),
          getId: id,
        );
        expect(cubit.state.items, isEmpty);
      });
    });
  });

  group('PagingCancelToken', () {
    test('cancel is idempotent and completes whenCancelled', () async {
      final PagingCancelToken token = PagingCancelToken();
      expect(token.isCancelled, isFalse);
      token
        ..cancel()
        ..cancel();
      expect(token.isCancelled, isTrue);
      await expectLater(token.whenCancelled, completes);
    });
  });

  group('PagingModel', () {
    test('defaults, skipFromPage and JSON', () {
      const PagingModel model = PagingModel(
        page: 3,
        limit: 20,
        searchText: 'q',
      );
      expect(model.skipFromPage, 40);
      expect(const PagingModel().skipFromPage, 0);
      expect(const PagingModel().hasNext, isFalse);
      expect(PagingModel.fromJson(model.toJson()), model);
      expect(model.copyWith(page: 1).skipFromPage, 0);
    });
  });

  test('PaginatedResponse holds the items and hasNext', () {
    final PaginatedResponse<int> response = PaginatedResponse<int>(
      items: <int>[1, 2],
      hasNext: true,
    );
    expect(response.items, <int>[1, 2]);
    expect(response.hasNext, isTrue);
  });
}
