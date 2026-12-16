import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_errors.dart';

class _Repository extends SimplexBaseRepository {
  Future<Either<AppError, int>> run(
    Future<String> call,
    int Function(String data) map,
  ) => processApiCall<String, int>(call: call, onSuccess: map);
}

class _Cubit extends SimplexCubit<String> {
  _Cubit() : super('initial');

  Future<void> load(
    Future<Either<AppError, String>> call, {
    String Function(String data)? onSuccess,
  }) => handleAPICall<String>(
    call: call,
    onSuccess: onSuccess ?? (String data) => 'success:$data',
    onFailure: (String error) => 'failure:$error',
  );
}

void main() {
  group('processApiCall', () {
    test('maps ApiException to AppError', () async {
      final Either<AppError, int> result = await _Repository().run(
        Future<String>.error(
          const ApiException.serverException(message: 'Nope'),
        ),
        int.parse,
      );
      expect(
        result,
        left<AppError, int>(const AppError.serverError(message: 'Nope')),
      );
    });

    test('maps any other Exception to a generic serverError', () async {
      final Either<AppError, int> result = await _Repository().run(
        Future<String>.value('x'),
        int.parse,
      ); // FormatException
      expect(
        result,
        left<AppError, int>(
          const AppError.serverError(message: 'Server Error'),
        ),
      );
    });

    test(
      'maps an Error thrown while mapping to a generic serverError instead of throwing',
      () async {
        final Either<AppError, int> result = await _Repository().run(
          Future<String>.value('1'),
          (String data) => (data as dynamic) as int,
        ); // TypeError
        expect(
          result,
          left<AppError, int>(
            const AppError.serverError(message: 'Server Error'),
          ),
        );
      },
    );
  });

  group('handleAPICall', () {
    test('emits the success state', () async {
      final _Cubit cubit = _Cubit();
      addTearDown(cubit.close);
      await cubit.load(Future<Either<AppError, String>>.value(right('a')));
      expect(cubit.state, 'success:a');
    });

    test('emits the failure state for Left', () async {
      final _Cubit cubit = _Cubit();
      addTearDown(cubit.close);
      await cubit.load(
        Future<Either<AppError, String>>.value(
          left(const AppError.serverError(message: 'Down')),
        ),
      );
      expect(cubit.state, 'failure:Down');
    });

    test(
      'emits a failure state when the call throws a non-AppError instead of leaving the UI stuck',
      () async {
        final _Cubit cubit = _Cubit();
        addTearDown(cubit.close);
        await cubit.load(
          Future<Either<AppError, String>>.error(StateError('bug')),
        );
        expect(cubit.state, 'failure:Server Error');
      },
    );

    test('emits a failure state when onSuccess throws', () async {
      final _Cubit cubit = _Cubit();
      addTearDown(cubit.close);
      await cubit.load(
        Future<Either<AppError, String>>.value(right('a')),
        onSuccess: (String data) => throw TypeError(),
      );
      expect(cubit.state, 'failure:Server Error');
    });

    test(
      'does nothing and does not throw when the cubit closes during the call',
      () async {
        final _Cubit cubit = _Cubit();
        final Future<void> pending = cubit.load(
          Future<Either<AppError, String>>.delayed(
            const Duration(milliseconds: 10),
            () => right('late'),
          ),
        );
        await cubit.close();
        await expectLater(pending, completes);
        expect(cubit.state, 'initial');
      },
    );
  });
}
