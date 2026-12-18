# Simplex

**Simplex** is a lightweight, standardized Flutter framework designed to accelerate development by providing robust base classes for BLoC/Cubit, advanced form management, and reusable utility modules.

Simplex requires Flutter 3.50.3 or later and Dart 3.14.3 or later. Its Material widgets use the standalone `material_ui` package. Apps upgrading to this version must migrate their Material imports to `package:material_ui/material_ui.dart` so their widget types and themes match Simplex.

---

## 🌟 Why Simplex?

Developing Flutter applications often involves repetitive boilerplate for state management, API integration, and form handling. **Simplex** aims to solve this by:
- **Reducing Boilerplate**: Base classes handle common tasks like loading states and error mapping.
- **Enforcing Consistency**: Provides a structured way to handle API responses and domain errors.
- **Improving DX**: Built-in caching, debounced searching, and simplified UI components.
- **Type Safety**: Leverages `freezed` and generics to ensure robust state transitions.

---

## 🚀 Core Features

-   **Standardized BLoC Architecture**: Inherit from `SimplexBloc` or `SimplexCubit` to handle API calls with built-in error mapping.
-   **Enhanced Pagination**: `PagingCubit` with support for infinite scrolling, debounced search, and **first-page caching**.
-   **Advanced Form Handling**: `Field<T>` with multiple validator support and `SimplexFormField` for consistent UI.
-   **Data Layer Abstraction**: Base classes for `RemoteSource` and `Repository` with automatic error conversion.
-   **Authentication Event Bus**: One stream for 401, 403 and session-expired errors from REST, GraphQL and Supabase calls.
-   **Caching & Logging**: Simple mixins for Cubit state caching and a standardized logging system.

---

## 🏗 Architecture Layers

### 1. Data Layer (`RemoteSource` & `Repository`)
Simplex provides a clean separation between raw API calls and domain logic.

#### **Remote Source**
Extend `SimplexRestRemoteSource` (Dio), `SimplexGraphqlRemoteSource` (Ferry) or `SimplexSupabaseRemoteSource`.

```dart
class UserRemoteSource extends SimplexRestRemoteSource {
  UserRemoteSource(super.dio);

  Future<User> getUser(String id) => executeRestApiCall(
        request: (Dio dio) => dio.get('/users/$id'),
        onResponse: (dynamic data) => User.fromJson(data as Map<String, dynamic>),
      );

  // A 401 here means "wrong password", not "session lost": don't sign the user out.
  Future<Session> signIn(SignInDto body) => executeRestApiCall(
        request: (Dio dio) => dio.post('/auth/sign-in', data: body.toJson()),
        onResponse: (dynamic data) => Session.fromJson(data as Map<String, dynamic>),
        notifyAuthErrors: false,
      );
}
```

REST calls:
- Treat any 2xx as success (201 and 204 included).
- Read the error message from `Message`, `message` (a string or a list), `error.message`, or RFC 7807 `detail`/`title`. A non-JSON error page falls back to a generic message.
- Throw `ApiException` for everything, including parse errors inside `onResponse`.

**Auth events.** A 401, a 403 or a session-expired error from any remote source is published on `SimplexAuthEventBus`, and the exception is still thrown. Listen once, app-wide:

```dart
SimplexAuthEventBus.instance.events.listen((AuthEvent event) {
  // event.type: unAuthenticated (401), forbidden (403) or sessionExpired
});
```

- Your Dio auth interceptor should refresh and retry. When the refresh fails, pass the error on, or reject with `DioException(requestOptions: options, error: ApiException.sessionExpiredException())`. Don't publish an event from the interceptor too.
- Several requests that fail together each publish an event, so make sign-out safe to run twice.
- Pass `notifyAuthErrors: false` (REST, GraphQL and Supabase) for calls where a 401/403 is an expected answer.
- `AuthEvent.code` carries the backend error code, so the listener can sign out only for a lost session or a blocked account, and leave other 403s (such as `EMAIL_NOT_VERIFIED`) to the feature.

#### **Error codes**
`ApiException` and `AppError` keep the backend's machine-readable error code when the server sends one. Read it with `error.code`. It comes from:
- REST: `code`, `error.code`, `errorCode` or `error_code` in the error body
- GraphQL: `extensions.response.code`, then `extensions.code`
- Supabase: `PostgrestException.code`, `AuthException.code`, `StorageException.error`, or the Edge Function's JSON error body

Branch on the code, never on the message text, which may be translated. `handleAPICall(onError:)` gives you the whole `AppError`:

```dart
await handleAPICall<Order>(
  call: _repository.placeOrder(cartId),
  onSuccess: (Order order) => state.copyWith(order: order),
  onError: (AppError error) => switch (error.code) {
    'EMAIL_NOT_VERIFIED' => state.copyWith(needsVerification: true),
    _ => state.copyWith(error: error.mapErrorMessage((String message) => message)),
  },
);
```

#### Localizing Simplex fallback messages

Simplex keeps backend-provided error messages as returned by the server. Its
own fallback messages (for example, when a response has no message) default to
English and can be resolved through the app's active localization at runtime.
The [localization setup guide](docs/localization.md) includes the app's Flutter
localization configuration, the complete English ARB catalog, and an
exhaustive mapping for every Simplex message key.

#### **Repository**
Use `SimplexBaseRepository` to wrap remote calls into an `EitherResponse`. It converts `ApiException` (data layer) into `AppError` (domain layer) automatically.

### 2. State Management (`SimplexBloc` & `SimplexCubit`)
The base BLoC classes provide `handleAPICall`, which bridges the Repository's `Either` response directly to your UI state updates.

### 3. Pagination with `PagingCubit`
The refactored `PagingCubit` handles infinite scrolling with ease.

```dart
final cubit = PagingCubit<int, User>(
  initialKey: 1,
  useCache: true, // Shows the cached first page at once; the first fetchNext() reloads it
  cacheKey: 'users', // Optional: needed when two lists share the same cubit type
  fetchFn: (page, search) async {
    final (items, nextKey) = await repository.getUsers(page: page, search: search);
    return (items, nextKey);
  },
);
```

### 4. Advanced Forms
`Field<T>` now supports multiple validators and a simplified state management.

```dart
final emailField = Field<String>(value: '').validate([
  (value) => value.isEmpty ? 'Required' : null,
  (value) => !value.contains('@') ? 'Invalid' : null,
]);
```

### 5. Text Fields
`SimplexTextField` wraps Flutter's `TextField` with Simplex decoration defaults and the OFTA, IFTA, NTCH and HINT label styles. IFTA is the default. It is a plain text input; use `SimplexFormField` when you need `Form` integration or validation.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:simplex/simplex_ui.dart';

SimplexTextField(
  labelText: 'Email address',
  hintText: 'name@example.com',
  keyboardType: TextInputType.emailAddress,
  // IFTA is the default; choose another style when it suits the form.
  labelStyle: AppFieldLabelStyle.infieldTop,
)
```

Choose a label style with `labelStyle`:

- `AppFieldLabelStyle.externalTop` (OFTA) places a persistent label above the field.
- `AppFieldLabelStyle.infieldTop` (IFTA) floats the label inside an unbroken outline. This is the default.
- `AppFieldLabelStyle.notchedBorder` (NTCH) uses a standard notched outline.
- `AppFieldLabelStyle.hintOnly` (HINT) shows the label as a hint that disappears after text entry.

Pass an `InputDecoration` through `inputDecoration` for other Material decoration settings. Explicit `SimplexTextField` properties, such as `labelText`, `hintText`, and border options, take precedence over matching values in that decoration.

See the [developer guide to field label styles](docs/form_field_label_styles.md) for the behavior and naming standard.

### 6. Logging
`SimplexAppLogger` writes everything the package logs. Replace its logger to change the printer, the output or the level, for example in release builds or in tests:

```dart
import 'package:logger/logger.dart';
import 'package:simplex/simplex_logging.dart';

SimplexAppLogger.logger = Logger(
  level: Level.warning,
  printer: SimplePrinter(),
);
```

`SupabaseLoggerClient` (pass it as `httpClient` to `SimplexSupabase.initialize`) logs each request and response. Credential headers such as `Authorization` and `apikey` are logged as `<redacted>`.

---

## 🔄 Migration Guide (0.0.8 to 0.0.9)

### Error codes
- `ApiException.serverException`, `unAuthorizedException` and `forbiddenException`, and `AppError.serverError`, `unAuthorized` and `unAuthenticated`, take an optional `code`. Their `when`/`maybeWhen` callbacks get the extra arguments, for example `serverError: (String message, String? code) => ...` and `unAuthorized: (String? message, String? code) => ...`. Code that creates these errors compiles unchanged.
- **401 vs 403 in the domain**: a 401 or an expired session is now `AppError.unAuthenticated`, and a 403 is `AppError.unAuthorized`. Before, all three were `unAuthorized`. Both keep the server message, so `onFailure` shows it instead of a generic text.
- If you only need the text, `error.mapErrorMessage((String message) => message)` keeps working for every case and needs no change.

## 🔄 Migration Guide (0.0.7 to 0.0.8)

### Paging Refactor
- **State Change**: `PagingState.pages` (List of Lists) is now `PagingState.items` (Flat List).
- **Key Change**: `PagingState.keys` is replaced by `initialKey` and `nextKey`.
- **Method Change**: `prependItem`, `appendItem`, `deleteItem`, and `updateItem` now operate on the flat `items` list.

### Error Pipeline
- **REST auth events**: 401/403 REST responses are now published on `SimplexAuthEventBus`, as GraphQL and Supabase already were. If your Dio auth interceptor publishes its own event after a failed refresh, remove that call, and pass `notifyAuthErrors: false` to sign-in style calls.
- **REST status**: any 2xx is a success. Before, anything but 200 threw.
- **No stuck loading**: a non-`AppError` thrown inside `handleAPICall` (or inside `onSuccess`) now emits `onFailure`. An `AppError` with no `onInvalid` also falls back to `onFailure`.
- **Connection errors**: map to `ApiException.network()` instead of a timeout.

---

## 🛠 Getting Started

### Installation
Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  simplex:
    git: https://github.com/basnetjiten/simplex.git
```

### Code Generation
Simplex relies on `freezed` and `json_serializable`. Run the generator:

```bash
dart run build_runner build
```

---

## 📄 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
