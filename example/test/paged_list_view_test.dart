import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simplex_example/core/widgets/paged_list_view.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_typedefs.dart';

Future<PagingCubit<int, String>> _pump(
  WidgetTester tester,
  PagingFetchFn<int, String> fetchFn,
) async {
  final PagingCubit<int, String> cubit = PagingCubit<int, String>(
    initialKey: 1,
    fetchFn: fetchFn,
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: BlocProvider<PagingCubit<int, String>>.value(
          value: cubit,
          child: PagedListView<int, String>(
            itemBuilder: (_, String item) =>
                SizedBox(height: 100, child: Text(item)),
          ),
        ),
      ),
    ),
  );
  return cubit;
}

void main() {
  testWidgets('loads pages until the screen is full, then on scroll', (
    WidgetTester tester,
  ) async {
    final List<int> calls = <int>[];
    await _pump(tester, (int page, String? search) async {
      calls.add(page);
      return (<String>['$page-a', '$page-b'], page < 20 ? page + 1 : null);
    });
    for (int i = 0; i < 30; i++) {
      await tester.pump();
    }
    final int filled = calls.length;
    expect(filled, inInclusiveRange(3, 6));

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(calls.length, greaterThan(filled));
    expect(calls.length, lessThan(20));
  });

  testWidgets('a failed page waits for a tap on Retry', (
    WidgetTester tester,
  ) async {
    int failures = 0;
    bool offline = true;
    await _pump(tester, (int page, String? search) async {
      if (page == 2 && offline) {
        failures++;
        throw 'offline';
      }
      return (<String>['item $page'], page < 2 ? page + 1 : null);
    });
    for (int i = 0; i < 10; i++) {
      await tester.pump();
    }
    expect(failures, 1);
    expect(find.text('item 1'), findsOneWidget);
    expect(find.text('offline'), findsOneWidget);

    offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('item 2'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('an empty list shows the empty text', (
    WidgetTester tester,
  ) async {
    await _pump(tester, (int page, String? search) async => (<String>[], null));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet.'), findsOneWidget);
  });
}
