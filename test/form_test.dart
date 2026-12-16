import 'package:flutter_test/flutter_test.dart';
import 'package:simplex/simplex_forms.dart';

String? _required(String value) => value.isEmpty ? 'Required' : null;

String? _minLength(String value) => value.length < 3 ? 'Too short' : null;

class _LoginForm with FormMixin {
  _LoginForm(this.email, this.password);

  final Field<String> email;
  final Field<String> password;

  @override
  List<Field<dynamic>> get fields => <Field<dynamic>>[email, password];
}

void main() {
  group('Field', () {
    test('starts invalid and without an error', () {
      const Field<String> field = Field<String>(value: '');
      expect(field.isValid, isFalse);
      expect(field.hasError, isFalse);
      expect(field.isFieldValid, isFalse);
      expect(field.obscureText, isFalse);
    });

    test('validate keeps the first failing message', () {
      final Field<String> field = const Field<String>(
        value: '',
      ).validate(<String? Function(String)>[_required, _minLength]);
      expect(field.errorMessage, 'Required');
      expect(field.hasError, isTrue);
      expect(field.isValid, isFalse);
      expect(field.isFieldValid, isFalse);
    });

    test('validate runs the next validator when the first passes', () {
      final Field<String> field = const Field<String>(
        value: 'ab',
      ).validate(<String? Function(String)>[_required, _minLength]);
      expect(field.errorMessage, 'Too short');
    });

    test(
      'validate clears the error and marks the field valid when all pass',
      () {
        final Field<String> field = const Field<String>(
          value: 'abc',
          errorMessage: 'Old',
        ).validate(<String? Function(String)>[_required, _minLength]);
        expect(field.errorMessage, isNull);
        expect(field.isValid, isTrue);
        expect(field.isFieldValid, isTrue);
      },
    );

    test('update keeps the value and obscureText unless given', () {
      const Field<String> field = Field<String>(
        value: 'secret',
        obscureText: true,
      );
      final Field<String> updated = field.update(errorMessage: 'Wrong');
      expect(updated.value, 'secret');
      expect(updated.obscureText, isTrue);
      expect(updated.errorMessage, 'Wrong');
      expect(
        updated.isValid,
        isFalse,
        reason: 'an error message makes the field invalid',
      );
    });

    test(
      'update without an error marks the field valid unless isValid is given',
      () {
        const Field<String> field = Field<String>(
          value: 'a',
          errorMessage: 'Bad',
        );
        expect(field.update(value: 'b').isValid, isTrue);
        expect(field.update(value: 'b').errorMessage, isNull);
        expect(field.update(value: 'b', isValid: false).isValid, isFalse);
        expect(field.update(obscureText: true).obscureText, isTrue);
      },
    );

    test('round-trips through JSON with a value converter', () {
      const Field<int> field = Field<int>(
        value: 42,
        errorMessage: 'e',
        isValid: true,
        obscureText: true,
      );
      final Map<String, dynamic> json = field.toJson((int value) => value);
      expect(json, <String, dynamic>{
        'value': 42,
        'errorMessage': 'e',
        'isValid': true,
        'obscureText': true,
      });
      expect(
        Field<int>.fromJson(json, (Object? value) => value! as int),
        field,
      );
    });

    test('equality and hashCode follow the fields', () {
      expect(const Field<String>(value: 'a'), const Field<String>(value: 'a'));
      expect(
        const Field<String>(value: 'a').hashCode,
        const Field<String>(value: 'a').hashCode,
      );
      expect(
        const Field<String>(value: 'a'),
        isNot(const Field<String>(value: 'b')),
      );
      expect(const Field<String>(value: 'a').toString(), contains('a'));
    });
  });

  group('FormMixin', () {
    test('is valid only when every field is valid', () {
      final Field<String> valid = const Field<String>(
        value: 'a@b.c',
      ).validate(<String? Function(String)>[_required]);
      final Field<String> invalid = const Field<String>(
        value: '',
      ).validate(<String? Function(String)>[_required]);

      expect(_LoginForm(valid, valid).isValid, isTrue);
      expect(_LoginForm(valid, valid).isNotValid, isFalse);
      expect(_LoginForm(valid, invalid).isValid, isFalse);
      expect(_LoginForm(valid, invalid).isNotValid, isTrue);
    });
  });

  group('BlocStatus', () {
    test('getters', () {
      expect(const BlocStatus.loading().isLoading, isTrue);
      expect(const BlocStatus.error(error: 'x').isError, isTrue);
      expect(const BlocStatus.success().isSuccess, isTrue);
      expect(
        const BlocStatus.successWithData(
          apiData: ApiData<int>.fromData(data: 1),
        ).isSuccess,
        isTrue,
      );
      for (final BlocStatus status in <BlocStatus>[
        const BlocStatus.initial(),
        const BlocStatus.invalid(message: 'x'),
      ]) {
        expect(
          status.isLoading || status.isError || status.isSuccess,
          isFalse,
          reason: '$status',
        );
      }
    });

    test('when routes to the matching case', () {
      String describe(BlocStatus status) => status.when(
        initial: () => 'initial',
        invalid: (String? message) => 'invalid:$message',
        loading: () => 'loading',
        success: (String? message) => 'success:$message',
        error: (String? error) => 'error:$error',
        successWithData: (ApiData<dynamic> data, String? message) =>
            'data:${data.as<int>()}:$message',
      );

      expect(describe(const BlocStatus.initial()), 'initial');
      expect(describe(const BlocStatus.invalid(message: 'm')), 'invalid:m');
      expect(describe(const BlocStatus.loading()), 'loading');
      expect(describe(const BlocStatus.success(message: 'ok')), 'success:ok');
      expect(describe(const BlocStatus.error(error: 'bad')), 'error:bad');
      expect(
        describe(
          const BlocStatus.successWithData(
            apiData: ApiData<int>.fromData(data: 7),
            message: 'm',
          ),
        ),
        'data:7:m',
      );
    });
  });

  group('ApiData', () {
    test('as returns the data with the requested type', () {
      const ApiData<String> data = ApiData<String>.fromData(
        data: 'hello',
        message: 'm',
      );
      expect(data.as<String>(), 'hello');
      expect(data.message, 'm');
      expect(data.toString(), 'ApiData(hello)');
    });

    test('as throws for a wrong type', () {
      const ApiData<String> data = ApiData<String>.fromData(data: 'hello');
      expect(() => data.as<int>(), throwsA(isA<TypeError>()));
    });

    test('as refuses Object as the type', () {
      const ApiData<String> data = ApiData<String>.fromData(data: 'hello');
      expect(
        () => data.as<Object>(),
        throwsA(anyOf(isA<AssertionError>(), isA<ArgumentError>())),
      );
    });
  });
}
