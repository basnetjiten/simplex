# simplex_flutter

[![pub package](https://img.shields.io/pub/v/simplex_flutter.svg)](https://pub.dev/packages/simplex_flutter)
[![pub points](https://img.shields.io/pub/points/simplex_flutter)](https://pub.dev/packages/simplex_flutter/score)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Building blocks for Flutter apps that talk to a backend: one consistent path from the network to the
screen, whether the backend is REST, GraphQL or Supabase.

You write the request and the state. Simplex handles the errors, the loading state, the pagination
and the expired sessions in between.

## Features

- **Three clients, one error type.** REST (Dio), GraphQL (Ferry) and Supabase calls all fail with a typed `ApiException`.
- **Repositories that don't throw.** They return `Either<AppError, T>`, ready for your state layer.
- **Cubits and blocs that don't get stuck.** `handleAPICall` always ends in a success or a failure state.
- **Pagination.** Infinite lists with search, retry, local edits and first-page caching.
- **Session handling.** One stream reports 401, 403 and expired sessions from every client.
- **Forms and UI.** Validated fields, styled text fields, cached images and debounced search.

## Contents

- [Getting started](#getting-started)
- [Quick start](#quick-start)
- [How it works](#how-it-works)
- [Usage](#usage): [remote sources](#remote-sources), [error handling](#error-handling),
  [sessions](#sessions), [pagination](#pagination), [search](#search), [forms](#forms),
  [widgets](#widgets), [configuration](#configuration)
- [Guides](#guides)
- [Example app](#example-app)
- [Contributing](#contributing)

## Getting started

Simplex needs Flutter 3.50.3 and Dart 3.14.3 or later. It runs on Android, iOS, macOS, Windows and
Linux, but not on the web.

Add it to your `pubspec.yaml`, together with the packages your own code imports:

```yaml
dependencies:
  simplex_flutter: ^0.2.0
  flutter_bloc: ^9.1.1
  fpdart: ^1.2.0       # Either
  material_ui: ^1.14.0

  # Only the clients you use:
  dio: ^5.11.0              # REST
  ferry: ^0.16.1            # GraphQL
  supabase_flutter: ^2.18.0 # Supabase
```

Then import it:

```dart
import 'package:simplex_flutter/simplex_flutter.dart';
```

> [!IMPORTANT]
> Simplex's widgets use the standalone [`material_ui`](https://pub.dev/packages/material_ui) package.
> Import `package:material_ui/material_ui.dart` in your app instead of
> `package:flutter/material.dart`, so that widget and theme types match.

<details>
<summary>Import only the parts you need</summary>

| `package:simplex_flutter/...` | Contains |
|---|---|
| `simplex_base.dart` | Remote sources, `SimplexBaseRepository`, `SimplexCubit`, `SimplexBloc`, `SimplexSupabase`, `Env` |
| `simplex_core.dart` | `SimplexAuthEventBus`, `AuthEvent`, `AuthErrorInterceptor` |
| `simplex_errors.dart` | `ApiException`, `AppError`, `SocialAuthException` |
| `simplex_extensions.dart` | `mapErrorMessage`, client error mappers, string and date helpers |
| `simplex_forms.dart` | `Field`, `FormMixin`, `BlocStatus`, `ApiData` |
| `simplex_helpers.dart` | `CubitCacheMixin`, `CubitCacheStoreHelper` |
| `simplex_localizations.dart` | `SimplexMessages`, `SimplexMessageKey` |
| `simplex_logging.dart` | `SimplexAppLogger` |
| `simplex_paging.dart` | `PagingCubit`, `PagingState`, `PaginatedResponse` |
| `simplex_query.dart` | `QueryFilterBloc` |
| `simplex_typedefs.dart` | `EitherResponse`, `PagingFetchFn` |
| `simplex_ui.dart` | `SimplexTextField`, `SimplexFormField`, `SimplexCachedNetworkImage`, `SimplexSvgImage` |

</details>

## Quick start

This is a complete app that loads a to-do list from a public test API. Paste the five parts into
`main.dart` in order, and run it.

**1. Model**

```dart
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simplex_flutter/simplex_flutter.dart';

class Todo {
  const Todo({required this.id, required this.title, required this.completed});

  factory Todo.fromJson(Map<String, dynamic> json) => Todo(
        id: '${json['id']}',
        title: json['title'] as String,
        completed: json['completed'] as bool,
      );

  final String id;
  final String title;
  final bool completed;
}
```

**2. Remote source.** Makes the request and parses the response. Any failure becomes an `ApiException`.

```dart
class TodoRemoteSource extends SimplexRestRemoteSource {
  TodoRemoteSource(super.dio);

  static const int pageSize = 20;

  Future<List<Todo>> getTodos({int page = 1, String? search}) => executeRestApiCall<List<Todo>>(
        request: (Dio dio) => dio.get(
          '/todos',
          queryParameters: <String, dynamic>{
            '_page': page,
            '_limit': pageSize,
            if (search != null && search.isNotEmpty) 'q': search,
          },
        ),
        onResponse: (dynamic data) => <Todo>[
          for (final dynamic json in data as List<dynamic>)
            Todo.fromJson(json as Map<String, dynamic>),
        ],
      );
}
```

**3. Repository.** Returns `Either<AppError, List<Todo>>` instead of throwing.

```dart
class TodoRepository extends SimplexBaseRepository {
  TodoRepository(this._source);

  final TodoRemoteSource _source;

  EitherResponse<List<Todo>> getTodos({int page = 1, String? search}) =>
      processApiCall<List<Todo>, List<Todo>>(
        call: _source.getTodos(page: page, search: search),
        onSuccess: (List<Todo> todos) => todos,
      );
}
```

**4. Cubit.** Turns the result into a state.

```dart
class TodosState {
  const TodosState({this.status = const BlocStatus.initial(), this.todos = const <Todo>[]});

  final BlocStatus status;
  final List<Todo> todos;
}

class TodosCubit extends SimplexCubit<TodosState> {
  TodosCubit(this._repository) : super(const TodosState());

  final TodoRepository _repository;

  Future<void> load() async {
    emit(const TodosState(status: BlocStatus.loading()));
    await handleAPICall<List<Todo>>(
      call: _repository.getTodos(),
      onSuccess: (List<Todo> todos) =>
          TodosState(status: const BlocStatus.success(), todos: todos),
      onFailure: (String message) => TodosState(status: BlocStatus.error(error: message)),
    );
  }
}
```

**5. Screen**

```dart
void main() {
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://jsonplaceholder.typicode.com'));
  final TodoRepository repository = TodoRepository(TodoRemoteSource(dio));

  runApp(
    MaterialApp(
      home: BlocProvider<TodosCubit>(
        create: (_) => TodosCubit(repository)..load(),
        child: const TodosPage(),
      ),
    ),
  );
}

class TodosPage extends StatelessWidget {
  const TodosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('To-dos')),
      body: BlocBuilder<TodosCubit, TodosState>(
        builder: (BuildContext context, TodosState state) => state.status.maybeWhen(
          success: (_) => ListView(
            children: <Widget>[
              for (final Todo todo in state.todos) ListTile(title: Text(todo.title)),
            ],
          ),
          error: (String? message) => Center(child: Text(message ?? 'Something went wrong')),
          orElse: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}
```

Turn off the network and run it again: the screen shows "No internet connection." without any extra
code. To load more than one page, continue with [Pagination](#pagination).

## How it works

```
Remote source  ──▶  Repository  ──▶  Cubit or Bloc  ──▶  Widget
throws              returns          emits a state
ApiException        Either<AppError, T>
     │
     └── 401, 403 or expired session ──▶  SimplexAuthEventBus  ──▶  app-wide sign-out
```

| Layer | Extend | Call | It gives you |
|---|---|---|---|
| Remote source | `SimplexRestRemoteSource`, `SimplexGraphqlRemoteSource` or `SimplexSupabaseRemoteSource` | `executeRestApiCall`, `executeGraphqlApiCall` or `executeSupabaseCall` | The parsed response, or an `ApiException` |
| Repository | `SimplexBaseRepository` | `processApiCall` | `Either<AppError, T>` |
| State | `SimplexCubit` or `SimplexBloc` | `handleAPICall` | A success or failure state |

Only the remote source knows which backend you use. The other layers stay the same.

## Usage

### Remote sources

The `getTodos` call from the quick start, for the other two clients.

**GraphQL**, with a request class [generated by Ferry](doc/networking.md#graphql-with-ferry):

```dart
class TodoGraphqlSource extends SimplexGraphqlRemoteSource {
  TodoGraphqlSource(super.client);

  Future<List<Todo>> getTodos({int page = 1, String? search}) async {
    final GGetTodosData data = await executeGraphqlApiCall(
      GGetTodosReq((GGetTodosReqBuilder b) => b
        ..vars.page = page
        ..vars.search = search),
    );
    return <Todo>[
      for (final GGetTodosData_todos todo in data.todos)
        Todo(id: todo.id, title: todo.title, completed: todo.completed),
    ];
  }
}
```

**Supabase**, after `SimplexSupabase.initialize(url: ..., publishableKey: ...)` in `main`:

```dart
class TodoSupabaseSource extends SimplexSupabaseRemoteSource {
  TodoSupabaseSource() : super(SimplexSupabase.client);

  static const int pageSize = 20;

  Future<List<Todo>> getTodos({int page = 1, String? search}) => executeSupabaseCall(() async {
        PostgrestFilterBuilder<List<Map<String, dynamic>>> query =
            supabaseClient.from('todos').select();
        if (search != null && search.isNotEmpty) {
          query = query.ilike('title', '%$search%');
        }
        final int start = (page - 1) * pageSize;
        final List<Map<String, dynamic>> rows = await query
            .order('created_at', ascending: false)
            .range(start, start + pageSize - 1);
        return rows.map(Todo.fromJson).toList();
      });
}
```

The [networking guide](doc/networking.md) covers client setup, uploads, token refresh, RPC, Storage,
Edge Functions and the exact error mapping.

### Error handling

`onFailure` receives a message that is ready to show. When the next state depends on *which* error
it was, use `onError` and switch on the backend's error code:

```dart
class CheckoutCubit extends SimplexCubit<CheckoutState> {
  CheckoutCubit(this._repository) : super(const CheckoutState.ready());

  final OrderRepository _repository;

  Future<void> placeOrder(String cartId) => handleAPICall<Order>(
        call: _repository.placeOrder(cartId),
        onSuccess: CheckoutState.placed,
        onError: (AppError error) => switch (error.code) {
          'OUT_OF_STOCK' => const CheckoutState.outOfStock(),
          'EMAIL_NOT_VERIFIED' => const CheckoutState.needsVerification(),
          _ => CheckoutState.failed(error.mapErrorMessage((String message) => message)),
        },
      );
}
```

See the [errors and sessions guide](doc/errors_and_sessions.md) for every error type and for
validation errors.

### Sessions

Every client reports 401, 403 and expired sessions on one stream. Listen once for the whole app:

```dart
final StreamSubscription<AuthEvent> subscription =
    SimplexAuthEventBus.instance.events.listen((AuthEvent event) {
  if (event.type != AuthErrorType.forbidden) signOut(event.message);
});
```

A 401 is a normal answer to a wrong password. Pass `notifyAuthErrors: false` to calls like sign-in,
so they don't sign the user out.

### Pagination

`PagingCubit<K, T>` loads pages of `T` by a key `K`: a page number, an offset or a cursor. Give it a
function that returns one page and the next key, or `null` after the last page:

```dart
PagingCubit<int, Todo> createTodosPaging(TodoRepository repository) => PagingCubit<int, Todo>(
      initialKey: 1,
      useCache: true, // Show the last first page at once while it reloads.
      cacheKey: 'todos',
      itemId: (Todo todo) => todo.id, // Skip rows that the next page repeats.
      fetchFn: (int page, String? search) async {
        final Either<AppError, List<Todo>> result =
            await repository.getTodos(page: page, search: search);
        return result.fold(
          (AppError error) => throw error.mapErrorMessage((String message) => message),
          (List<Todo> todos) =>
              (todos, todos.length == TodoRemoteSource.pageSize ? page + 1 : null),
        );
      },
    );
```

Copy [`PagedListView`](example/lib/core/widgets/paged_list_view.dart) from the example app into
yours. It shows any `PagingCubit`, with infinite scroll, pull to refresh, retry and an empty state:

```dart
class TodosPagedPage extends StatelessWidget {
  const TodosPagedPage({required this.repository, super.key});

  final TodoRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PagingCubit<int, Todo>>(
      create: (_) => createTodosPaging(repository)..fetchNext(),
      child: Scaffold(
        appBar: AppBar(title: const Text('To-dos')),
        body: PagedListView<int, Todo>(
          itemBuilder: (BuildContext context, Todo todo) => ListTile(title: Text(todo.title)),
        ),
      ),
    );
  }
}
```

Change the list without a reload:

```dart
final PagingCubit<int, Todo> paging = context.read<PagingCubit<int, Todo>>();

paging.prependItem(newTodo);
paging.updateItem(id: todo.id, updatedItem: todo, getId: (Todo t) => t.id);
paging.deleteItem(id: todo.id, getId: (Todo t) => t.id);
await paging.refresh();
```

> [!TIP]
> Create one `PagingCubit` per list. To use the same list on another page, pass it on with
> `BlocProvider.value`. The [pagination guide](doc/pagination.md) shows how, and explains caching,
> filters and cursors.

### Search

`QueryFilterBloc` waits until the user stops typing, 500 ms by default. Connect it to a
`PagingCubit`, which drops the results of outdated searches:

```dart
class SearchableTodos extends StatelessWidget {
  const SearchableTodos({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<QueryFilterBloc>(
      create: (_) => QueryFilterBloc(),
      child: BlocListener<QueryFilterBloc, QueryFilterState>(
        listener: (BuildContext context, QueryFilterState state) =>
            context.read<PagingCubit<int, Todo>>().changeSearch(state.query),
        child: Column(
          children: <Widget>[
            Builder(
              builder: (BuildContext context) => SimplexTextField(
                hintText: 'Search to-dos',
                onChanged: context.read<QueryFilterBloc>().onSearchOrFilterChange,
              ),
            ),
            Expanded(
              child: PagedListView<int, Todo>(
                itemBuilder: (_, Todo todo) => ListTile(title: Text(todo.title)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

### Forms

A `Field` holds a value and its error. Validate it with a list of functions; the first message wins:

```dart
final Field<String> email = const Field<String>(value: 'jane@').validate(
  <String? Function(String)>[
    (String value) => value.isEmpty ? 'Enter your email.' : null,
    (String value) => value.endsWith('@') ? 'Enter a valid email address.' : null,
  ],
);

print(email.isValid); // false
print(email.errorMessage); // Enter a valid email address.
```

The [forms guide](doc/forms.md) builds a complete sign-in form with `FormMixin`, a cubit and
`SimplexFormField`.

### Widgets

| Widget | Use it for |
|---|---|
| `SimplexTextField` | Plain text input, with four [label styles](doc/form_field_label_styles.md) |
| `SimplexFormField` | Text input inside a `Form`, with a validator and an optional password toggle |
| `SimplexCachedNetworkImage` | Network images with a disk cache, a shimmer placeholder and an error widget |
| `SimplexSvgImage` | SVG assets, with an optional tint |

```dart
Column(
  children: <Widget>[
    const SimplexTextField(
      labelText: 'Email address',
      hintText: 'name@example.com',
      labelStyle: AppFieldLabelStyle.externalTop,
    ),
    SimplexCachedNetworkImage(
      imageUrl: user.avatarUrl,
      width: 48,
      height: 48,
      fit: BoxFit.cover,
      errorWidget: const Icon(Icons.person),
    ),
    SimplexSvgImage(
      'assets/icons/logo.svg',
      width: 24,
      color: Colors.indigo,
      setColorFilter: true,
    ),
  ],
)
```

### Configuration

**Messages.** Server messages are shown as sent. Simplex's own messages, such as "No internet
connection.", are in English until you translate them. Return `null` to keep the default:

```dart
SimplexMessages.configure(
  (SimplexMessageKey key) => switch (key) {
    SimplexMessageKey.noInternetConnection => 'Sin conexión a internet.',
    SimplexMessageKey.sessionExpired => 'Tu sesión ha caducado.',
    _ => null,
  },
);
```

The [localization guide](doc/localization.md) connects this to `gen-l10n`.

**Logging.** Replace the logger to change the level, the format or the output. `Logger` comes from
[`logger`](https://pub.dev/packages/logger):

```dart
SimplexAppLogger.logger = Logger(
  level: kReleaseMode ? Level.warning : Level.debug,
  printer: SimplePrinter(),
);
```

**Environments.** Implement `EnvVars` once per environment, and call `Env.instance.initEnv(ProdEnv())`
before `runApp`. Then read values anywhere, for example `Env.instance.baseUrl`:

```dart
class ProdEnv extends EnvVars {
  @override
  String get baseUrl => 'https://api.example.com';

  @override
  String get graphqlEndPoint => 'https://api.example.com/graphql';

  @override
  String get androidClientId => 'android-client-id';

  @override
  String get iosClientId => 'ios-client-id';

  @override
  String get serverClientId => 'server-client-id';
}
```

## Guides

| Guide | Covers |
|---|---|
| [Networking](doc/networking.md) | REST, GraphQL and Supabase setup, token refresh, error mapping |
| [Errors and sessions](doc/errors_and_sessions.md) | `ApiException`, `AppError`, error codes, app-wide sign-out |
| [Pagination](doc/pagination.md) | A reusable list widget, sharing a list, caching, filters, cursors |
| [Forms](doc/forms.md) | `Field`, `FormMixin`, `BlocStatus`, a sign-in form |
| [Text field label styles](doc/form_field_label_styles.md) | The four label styles of `SimplexTextField` |
| [Localization](doc/localization.md) | Translating Simplex's messages with `gen-l10n` |
| [Migration](doc/migration.md) | Upgrading from an earlier version |

## Example app

The [example app](example) shows REST and GraphQL lists, forms, and a Supabase to-do list:

```sh
cd example
flutter run
```

## Contributing

Report bugs and suggest features in the [issue tracker](https://github.com/basnetjiten/simplex/issues).
Before you open a pull request, make sure these pass:

```sh
flutter analyze lib test
flutter test
```

See the [changelog](CHANGELOG.md) for what's new.

## License

[MIT](LICENSE)
