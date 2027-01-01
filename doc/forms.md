# Forms

A sign-in form, from the state to the screen.

- `Field<T>` holds a value, its error message and whether it is valid.
- `FormMixin` tells you whether every field of a state is valid.
- `BlocStatus` tells the screen what the form is doing.

## State

```dart
class SignInState with FormMixin {
  const SignInState({
    this.email = const Field<String>(value: ''),
    this.password = const Field<String>(value: '', obscureText: true),
    this.status = const BlocStatus.initial(),
  });

  final Field<String> email;
  final Field<String> password;
  final BlocStatus status;

  @override
  List<Field<dynamic>> get fields => <Field<dynamic>>[email, password];

  SignInState copyWith({Field<String>? email, Field<String>? password, BlocStatus? status}) =>
      SignInState(
        email: email ?? this.email,
        password: password ?? this.password,
        status: status ?? this.status,
      );
}
```

## Cubit

Validate on submit, then call the API:

```dart
class SignInCubit extends SimplexCubit<SignInState> {
  SignInCubit(this._repository) : super(const SignInState());

  final AuthRepository _repository;

  void emailChanged(String value) =>
      emit(state.copyWith(email: state.email.update(value: value)));

  void passwordChanged(String value) =>
      emit(state.copyWith(password: state.password.update(value: value)));

  void togglePassword() => emit(
        state.copyWith(
          password: state.password.update(obscureText: !state.password.obscureText),
        ),
      );

  Future<void> submit() async {
    final SignInState validated = state.copyWith(
      email: state.email.validate(<String? Function(String)>[
        (String value) => value.isEmpty ? 'Enter your email.' : null,
        (String value) => value.contains('@') ? null : 'Enter a valid email address.',
      ]),
      password: state.password.validate(<String? Function(String)>[
        (String value) => value.isEmpty ? 'Enter your password.' : null,
      ]),
    );
    if (validated.isNotValid) {
      emit(validated.copyWith(status: const BlocStatus.invalid()));
      return;
    }

    emit(validated.copyWith(status: const BlocStatus.loading()));
    await handleAPICall<Session>(
      call: _repository.signIn(validated.email.value, validated.password.value),
      onSuccess: (_) => state.copyWith(status: const BlocStatus.success()),
      onFailure: (String message) => state.copyWith(status: BlocStatus.error(error: message)),
    );
  }
}
```

## Screen

```dart
class SignInForm extends StatelessWidget {
  const SignInForm({super.key});

  @override
  Widget build(BuildContext context) {
    final SignInCubit cubit = context.read<SignInCubit>();

    return BlocConsumer<SignInCubit, SignInState>(
      listenWhen: (SignInState previous, SignInState current) =>
          previous.status != current.status,
      listener: (BuildContext context, SignInState state) => state.status.maybeWhen(
        error: (String? message) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? 'Something went wrong')),
        ),
        orElse: () => null,
      ),
      builder: (BuildContext context, SignInState state) => Column(
        children: <Widget>[
          SimplexFormField(
            labelText: 'Email',
            keyboardType: TextInputType.emailAddress,
            errorText: state.email.errorMessage,
            onChanged: cubit.emailChanged,
          ),
          SimplexFormField(
            labelText: 'Password',
            // This keyboard type adds the show/hide button.
            keyboardType: TextInputType.visiblePassword,
            obscureText: state.password.obscureText,
            onSuffixPressed: cubit.togglePassword,
            errorText: state.password.errorMessage,
            onChanged: cubit.passwordChanged,
          ),
          FilledButton(
            onPressed: state.status.isLoading ? null : cubit.submit,
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }
}
```

## `Field`

| Member | Purpose |
|---|---|
| `validate(validators)` | Returns a copy with the first error, or a valid copy when there is none |
| `update(value: ..., obscureText: ...)` | Returns a copy with the new values and without the error |
| `errorMessage`, `hasError` | The error to show |
| `isValid` | `true` after a successful `validate` or `update` |

`update` marks the field as valid because it clears the error, so always call `validate` before you
submit.

## `BlocStatus`

| Constructor | Getter |
|---|---|
| `BlocStatus.initial()` | |
| `BlocStatus.loading()` | `isLoading` |
| `BlocStatus.success({String? message})` | `isSuccess` |
| `BlocStatus.successWithData({required ApiData apiData, String? message})` | `isSuccess` |
| `BlocStatus.error({String? error})` | `isError` |
| `BlocStatus.invalid({String? message})` | |

## Using a Flutter `Form`

`SimplexFormField` is a `TextFormField`, so it also works with a `Form` and a `validator`:

```dart
SimplexFormField(
  labelText: 'New password',
  obscureText: true,
  validator: (String? value) =>
      (value ?? '').length < 8 ? 'Use at least 8 characters.' : null,
)
```
