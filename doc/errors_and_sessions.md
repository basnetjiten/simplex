# Errors and sessions

## From exception to message

Remote sources throw an `ApiException`. Repositories turn it into an `AppError`, and
`mapErrorMessage` turns that into text for the user:

| `ApiException` | `AppError` | Message |
|---|---|---|
| `serverException` | `serverError` | The server's message |
| `network` | `noInternet` | "No internet connection." |
| `unAuthorizedException` (401) | `unAuthenticated` | The server's message, or "Unauthenticated access." |
| `sessionExpiredException` | `unAuthenticated` | The server's message, or "Unauthenticated access." |
| `forbiddenException` (403) | `unAuthorized` | The server's message, or "Unauthorized access." |
| `timeOut` | `timeOut` | "Time out Error" |

`AppError` also has `validationError` and `unSupportedPlatform`, for errors that your own code raises.
You can [translate](localization.md) every message that doesn't come from the server.

## What a repository returns

`processApiCall` returns `EitherResponse<T>`, which is short for `Future<Either<AppError, T>>`. Use
`onSuccess` to map an API model to your own model:

```dart
class ProfileRepository extends SimplexBaseRepository {
  ProfileRepository(this._source);

  final ProfileRemoteSource _source;

  EitherResponse<Profile> getProfile(String id) => processApiCall<ProfileDto, Profile>(
        call: _source.getProfile(id),
        onSuccess: (ProfileDto dto) => Profile(id: dto.id, displayName: dto.name.trim()),
      );
}
```

| Thrown inside `call` or `onSuccess` | Result |
|---|---|
| `ApiException` | The matching `AppError` |
| Anything else, such as a `TypeError` while mapping | Logged, then `AppError.serverError` |
| `AppError` | Rethrown, so that `handleAPICall` can pass it to `onInvalid` |

You can read the result without a cubit:

```dart
final Either<AppError, List<Todo>> result = await repository.getTodos();

final String summary = result.match(
  (AppError error) => error.mapErrorMessage((String message) => 'Error: $message'),
  (List<Todo> todos) => '${todos.length} to-dos',
);
```

## `handleAPICall`

`SimplexCubit` and `SimplexBloc` share the same parameters:

| Parameter | Emits a state for |
|---|---|
| `onSuccess` | A success. Required |
| `onFailure` | A failure, given a message that is ready to show |
| `onError` | A failure, given the whole `AppError`. Used instead of `onFailure` when you pass both |
| `onInvalid` | An `AppError` that your code threw, such as a validation error. Without it, `onFailure` or `onError` is used |

Pass `onFailure`, `onError` or both. An unexpected exception also ends in a failure state, and nothing
is emitted after the cubit or bloc is closed.

In a bloc, also pass the event handler's emitter:

```dart
class TodosBloc extends SimplexBloc<TodosRequested, TodosState> {
  TodosBloc(this._repository) : super(const TodosState()) {
    on<TodosRequested>(_onRequested);
  }

  final TodoRepository _repository;

  Future<void> _onRequested(TodosRequested event, Emitter<TodosState> emit) async {
    emit(const TodosState(status: BlocStatus.loading()));
    await handleAPICall<List<Todo>>(
      emitter: emit,
      call: _repository.getTodos(),
      onSuccess: (List<Todo> todos) =>
          TodosState(status: const BlocStatus.success(), todos: todos),
      onFailure: (String message) => TodosState(status: BlocStatus.error(error: message)),
    );
  }
}
```

## Error codes

`error.code` holds the backend's code, such as `OUT_OF_STOCK`, when it sent one. Switch on the code
and never on the message, which may be translated. The [README](../README.md#error-handling) has an
example, and the [networking guide](networking.md) lists where each client reads the code.

## Validation errors

Throw an `AppError` to send it to `onInvalid`:

```dart
class PasswordRepository extends SimplexBaseRepository {
  PasswordRepository(this._source);

  final PasswordRemoteSource _source;

  EitherResponse<void> change(String password) => processApiCall<void, void>(
        call: _change(password),
        onSuccess: (_) {},
      );

  Future<void> _change(String password) async {
    if (password.length < 8) {
      throw const AppError.validationError(message: 'Use at least 8 characters.');
    }
    await _source.change(password);
  }
}

class PasswordCubit extends SimplexCubit<BlocStatus> {
  PasswordCubit(this._repository) : super(const BlocStatus.initial());

  final PasswordRepository _repository;

  Future<void> change(String password) async {
    emit(const BlocStatus.loading());
    await handleAPICall<void>(
      call: _repository.change(password),
      onSuccess: (_) => const BlocStatus.success(),
      onInvalid: (String message) => BlocStatus.invalid(message: message),
      onFailure: (String message) => BlocStatus.error(error: message),
    );
  }
}
```

## Signing out when the session ends

Every remote source reports 401, 403 and expired sessions on `SimplexAuthEventBus`, and still throws
the exception to its caller. Listen once, app-wide:

```dart
enum SessionStatus { signedIn, signedOut }

class SessionCubit extends Cubit<SessionStatus> {
  SessionCubit(this._tokens) : super(SessionStatus.signedIn) {
    _subscription = SimplexAuthEventBus.instance.events.listen(_onAuthEvent);
  }

  final TokenStore _tokens;
  late final StreamSubscription<AuthEvent> _subscription;

  // Codes that mean the account itself is blocked.
  static const Set<String> _blockedCodes = <String>{'ACCOUNT_LOCKED', 'ACCOUNT_DISABLED'};

  /// Call this after every sign-in. Without it, the next expired session is ignored.
  void signedIn() => emit(SessionStatus.signedIn);

  Future<void> _onAuthEvent(AuthEvent event) async {
    final bool shouldSignOut = switch (event.type) {
      AuthErrorType.unAuthenticated || AuthErrorType.sessionExpired => true,
      // The feature that made the call handles other 403s, such as EMAIL_NOT_VERIFIED.
      AuthErrorType.forbidden => _blockedCodes.contains(event.code),
    };
    if (!shouldSignOut || state == SessionStatus.signedOut) return;

    // Before the first await, so that a second event is ignored.
    emit(SessionStatus.signedOut);
    CubitCacheStoreHelper.clearAll(); // Cached lists belong to the previous user.
    await _tokens.clear();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
```

| `AuthEvent` field | Meaning |
|---|---|
| `type` | `unAuthenticated` (401), `forbidden` (403) or `sessionExpired` |
| `message` | The server's message, or a translatable default |
| `code` | The backend's error code, if any |

- Requests that fail together each send an event, so sign-out must be safe to trigger twice.
- Pass `notifyAuthErrors: false` to calls where a 401 or 403 is an expected answer, such as sign-in.
- When a token refresh fails, let the remote source send the event. See
  [Refreshing tokens](networking.md#refreshing-tokens).
