import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_query.dart';

void main() {
  const Duration debounce = Duration(milliseconds: 20);

  Future<void> settle() => Future<void>.delayed(debounce * 3);

  test('starts as a search with no query or filters', () {
    final QueryFilterBloc bloc = QueryFilterBloc();
    addTearDown(bloc.close);
    expect(bloc.state, const QueryFilterState.query());
    expect(bloc.state.isSearch, isTrue);
    expect(bloc.debounceDuration, const Duration(milliseconds: 500));
  });

  test('emits the query and filters after the debounce', () async {
    final QueryFilterBloc bloc = QueryFilterBloc(debounceDuration: debounce);
    addTearDown(bloc.close);

    bloc.onSearchOrFilterChange<String>(
      'shoes',
      filters: <String>['red'],
      isSearchOnly: false,
    );
    expect(
      bloc.state.query,
      isNull,
      reason: 'nothing happens before the debounce',
    );

    await settle();
    expect(bloc.state.query, 'shoes');
    expect(bloc.state.filters, <String>['red']);
    expect(bloc.state.isSearch, isFalse);
  });

  test('keeps only the last of several quick changes', () async {
    final QueryFilterBloc bloc = QueryFilterBloc(debounceDuration: debounce);
    addTearDown(bloc.close);
    final List<QueryFilterState> states = <QueryFilterState>[];
    final StreamSubscription<QueryFilterState> sub = bloc.stream.listen(
      states.add,
    );
    addTearDown(sub.cancel);

    bloc
      ..onSearchOrFilterChange<String>('s')
      ..onSearchOrFilterChange<String>('sh')
      ..onSearchOrFilterChange<String>('sho');
    await settle();

    expect(states, <QueryFilterState>[
      const QueryFilterState.query(query: 'sho'),
    ]);
  });

  test('a cleared search clears the query', () async {
    final QueryFilterBloc bloc = QueryFilterBloc(debounceDuration: debounce);
    addTearDown(bloc.close);

    bloc.onSearchOrFilterChange<String>('a');
    await settle();
    bloc.onSearchOrFilterChange<String>(null);
    await settle();

    expect(bloc.state.query, isNull);
  });
}
