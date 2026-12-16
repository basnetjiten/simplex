// ignore_for_file: deprecated_member_use_from_same_package
import 'package:bloc/bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_errors.dart';
import 'package:simplex/simplex_paging.dart';

typedef _Call = Future<Either<AppError, String>>;

final class _Load {
  const _Load(
    this.call, {
    this.withOnError = false,
    this.withOnInvalid = false,
  });

  /// Builds the call when the event is handled, so a failing future has a
  /// listener as soon as it exists.
  final _Call Function() call;
  final bool withOnError;
  final bool withOnInvalid;
}

class _Bloc extends SimplexBloc<_Load, String> {
  _Bloc() : super('idle') {
    on<_Load>(
      (_Load event, Emitter<String> emit) => handleAPICall<String>(
        emitter: emit,
        call: event.call(),
        onSuccess: (String data) => 'success:$data',
        onFailure: (String error) => 'failure:$error',
        onError: event.withOnError
            ? (AppError error) => 'error:${error.code}'
            : null,
        onInvalid: event.withOnInvalid
            ? (String error) => 'invalid:$error'
            : null,
      ),
    );
  }

  Future<(List<int>, int?)> page(
    int page,
    Future<Either<AppError, PaginatedResponse<int>>> call,
  ) => handlePagingCall<int, PaginatedResponse<int>>(page: page, call: call);
}

class _Cubit extends SimplexCubit<String> {
  _Cubit() : super('idle');

  Future<void> load(_Call call, {bool withOnInvalid = false}) =>
      handleAPICall<String>(
        call: call,
        onSuccess: (String data) => 'success:$data',
        onFailure: (String error) => 'failure:$error',
        onInvalid: withOnInvalid ? (String error) => 'invalid:$error' : null,
      );

  Future<(List<int>, int?)> page(
    int page,
    Future<Either<AppError, PaginatedResponse<int>>> call,
  ) => handlePagingCall<int, PaginatedResponse<int>>(page: page, call: call);
}

class _LegacyBloc extends SimplexBlocBase<Object, String> {
  _LegacyBloc() : super('idle');

  Future<void> load(_Call call, {bool withOnInvalid = false}) =>
      handleAPICall<String>(
        call: call,
        onSuccess: (String data) => 'success:$data',
        onFailure: (String error) => 'failure:$error',
        onInvalid: withOnInvalid ? (String error) => 'invalid:$error' : null,
      );
}

_Call _right(String data) =>
    Future<Either<AppError, String>>.value(right(data));

_Call _left(AppError error) =>
    Future<Either<AppError, String>>.value(left(error));

_Call _throws(Object error) => Future<Either<AppError, String>>.error(error);

Future<Either<AppError, PaginatedResponse<int>>> _pageOf(
  List<int> items, {
  required bool hasNext,
}) => Future<Either<AppError, PaginatedResponse<int>>>.value(
  right(PaginatedResponse<int>(items: items, hasNext: hasNext)),
);

Future<String> _settle(_Bloc bloc, _Load event) async {
  final Future<String> next = bloc.stream.first;
  bloc.add(event);
  return next;
}

void main() {
  group('SimplexBloc.handleAPICall', () {
    test('emits through the event emitter', () async {
      final _Bloc bloc = _Bloc();
      addTearDown(bloc.close);
      expect(await _settle(bloc, _Load(() => _right('a'))), 'success:a');
      expect(
        await _settle(bloc, _Load(() => _left(const AppError.noInternet()))),
        'failure:No internet connection.',
      );
    });

    test('onError gets the whole AppError and wins over onFailure', () async {
      final _Bloc bloc = _Bloc();
      addTearDown(bloc.close);
      expect(
        await _settle(
          bloc,
          _Load(
            () => _left(
              const AppError.serverError(message: 'x', code: 'OUT_OF_STOCK'),
            ),
            withOnError: true,
          ),
        ),
        'error:OUT_OF_STOCK',
      );
    });

    test(
      'a thrown AppError goes to onInvalid when given, else to the failure state',
      () async {
        final _Bloc bloc = _Bloc();
        addTearDown(bloc.close);
        const AppError invalid = AppError.validationError(message: 'Bad input');
        expect(
          await _settle(
            bloc,
            _Load(() => _throws(invalid), withOnInvalid: true),
          ),
          'invalid:Bad input',
        );
        expect(
          await _settle(bloc, _Load(() => _throws(invalid))),
          'failure:Bad input',
        );
        expect(
          await _settle(bloc, _Load(() => _throws(invalid), withOnError: true)),
          'error:null',
        );
      },
    );

    test('an unexpected error ends in the failure state', () async {
      final _Bloc bloc = _Bloc();
      addTearDown(bloc.close);
      expect(
        await _settle(bloc, _Load(() => _throws(StateError('bug')))),
        'failure:Server Error',
      );
    });
  });

  group('SimplexCubit.handleAPICall', () {
    test('a thrown AppError goes to onInvalid when given', () async {
      final _Cubit cubit = _Cubit();
      addTearDown(cubit.close);
      await cubit.load(
        _throws(const AppError.validationError(message: 'Bad')),
        withOnInvalid: true,
      );
      expect(cubit.state, 'invalid:Bad');
    });

    test('does nothing when called after close', () async {
      final _Cubit cubit = _Cubit();
      await cubit.close();
      await cubit.load(_right('a'));
      expect(cubit.state, 'idle');
    });
  });

  group('handlePagingCall', () {
    test('returns the items and the next page while there is one', () async {
      final _Cubit cubit = _Cubit();
      addTearDown(cubit.close);
      final (List<int> items, int? next) = await cubit.page(
        2,
        _pageOf(<int>[1, 2], hasNext: true),
      );
      expect(items, <int>[1, 2]);
      expect(next, 3);

      final (List<int> lastItems, int? none) = await cubit.page(
        3,
        _pageOf(<int>[3], hasNext: false),
      );
      expect(lastItems, <int>[3]);
      expect(none, isNull);
    });

    test('throws the error message so a PagingCubit can show it', () async {
      final _Bloc bloc = _Bloc();
      addTearDown(bloc.close);
      final (List<int> items, int? next) = await bloc.page(
        1,
        _pageOf(<int>[1], hasNext: false),
      );
      expect(items, <int>[1]);
      expect(next, isNull);
      await expectLater(
        bloc.page(
          1,
          Future<Either<AppError, PaginatedResponse<int>>>.value(
            left(const AppError.timeOut(message: 'Slow')),
          ),
        ),
        throwsA(
          isA<Exception>().having(
            (Exception e) => e.toString(),
            'message',
            contains('Slow'),
          ),
        ),
      );
    });
  });

  group('SimplexBlocBase (deprecated)', () {
    test('emits success and failure states', () async {
      final _LegacyBloc bloc = _LegacyBloc();
      addTearDown(bloc.close);
      await bloc.load(_right('a'));
      expect(bloc.state, 'success:a');
      await bloc.load(_left(const AppError.serverError(message: 'Down')));
      expect(bloc.state, 'failure:Down');
    });

    test('routes a thrown AppError to onInvalid only', () async {
      final _LegacyBloc bloc = _LegacyBloc();
      addTearDown(bloc.close);
      await bloc.load(
        _throws(const AppError.validationError(message: 'Bad')),
        withOnInvalid: true,
      );
      expect(bloc.state, 'invalid:Bad');
      await bloc.load(
        _throws(const AppError.validationError(message: 'Ignored')),
      );
      expect(bloc.state, 'invalid:Bad');
    });

    test(
      'keeps its state when the call throws something else, and after close',
      () async {
        final _LegacyBloc bloc = _LegacyBloc();
        await bloc.load(_throws(StateError('bug')));
        expect(bloc.state, 'idle');
        await bloc.close();
        await bloc.load(_right('late'));
        expect(bloc.state, 'idle');
      },
    );
  });
}
