# Networking

- [REST with Dio](#rest-with-dio)
- [GraphQL with Ferry](#graphql-with-ferry)
- [Supabase](#supabase)

All three remote sources follow the same rules:

- They return the parsed response, or throw an `ApiException`.
- They report 401, 403 and expired sessions on `SimplexAuthEventBus`. Pass `notifyAuthErrors: false`
  to calls where a 401 or 403 is an expected answer, such as sign-in.

## REST with Dio

Create one `Dio` for the app and share it between remote sources:

```dart
Dio createDio(TokenStore tokens) => Dio(
      BaseOptions(
        baseUrl: 'https://api.example.com',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
    )..interceptors.add(AuthInterceptor(tokens));
```

Extend `SimplexRestRemoteSource` and wrap each endpoint in `executeRestApiCall`. `onResponse` runs
only for a 2xx status:

```dart
class AccountRemoteSource extends SimplexRestRemoteSource {
  AccountRemoteSource(super.dio);

  // POST with a JSON body.
  Future<Todo> createTodo(String title) => executeRestApiCall<Todo>(
        request: (Dio dio) => dio.post('/todos', data: <String, dynamic>{'title': title}),
        onResponse: (dynamic data) => Todo.fromJson(data as Map<String, dynamic>),
      );

  // DELETE that answers 204 No Content.
  Future<void> deleteTodo(String id) => executeRestApiCall<void>(
        request: (Dio dio) => dio.delete('/todos/$id'),
        onResponse: (_) {},
      );

  // Multipart upload.
  Future<String> uploadAvatar(String filePath) => executeRestApiCall<String>(
        request: (Dio dio) async => dio.post(
          '/me/avatar',
          data: FormData.fromMap(<String, dynamic>{
            'file': await MultipartFile.fromFile(filePath),
          }),
        ),
        onResponse: (dynamic data) => (data as Map<String, dynamic>)['url'] as String,
      );

  // Here a 401 means "wrong password", not "session lost".
  Future<Session> signIn(String email, String password) => executeRestApiCall<Session>(
        request: (Dio dio) => dio.post(
          '/auth/sign-in',
          data: <String, dynamic>{'email': email, 'password': password},
        ),
        onResponse: (dynamic data) => Session.fromJson(data as Map<String, dynamic>),
        notifyAuthErrors: false,
      );
}
```

### REST errors

| Situation | `ApiException` |
|---|---|
| Any 2xx status | None: `onResponse` runs, and an empty body arrives as `{}` |
| 401 | `unAuthorizedException` |
| 403 | `forbiddenException` |
| Any other status | `serverException` |
| Connect, send or receive timeout | `timeOut` |
| No connection | `network` |
| `onResponse` throws, for example on unexpected JSON | Logged, then `serverException` |
| An interceptor rejects with an `ApiException` in `DioException.error` | That `ApiException` |

| Read from the body | Fields, in order |
|---|---|
| Message | `Message`, `message` (a string or a list), `error.message`, `detail`, `title` |
| Code | `code`, `error.code`, `errorCode`, `error_code` |

### Refreshing tokens

Attach the token, refresh it on a 401 and retry once. When the refresh fails, reject with
`ApiException.sessionExpiredException()`. The remote source then sends one `sessionExpired` event, so
don't send one from the interceptor. This works for REST and for GraphQL calls over the same `Dio`:

```dart
/// Your own token storage and refresh call.
abstract class TokenStore {
  Future<String?> get accessToken;

  /// Gets new tokens and returns whether it worked. Must not use the [Dio]
  /// that has the [AuthInterceptor].
  Future<bool> refresh();

  Future<void> clear();
}

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor(this._tokens, {Dio? retryDio}) : _retryDio = retryDio ?? Dio();

  final TokenStore _tokens;
  final Dio _retryDio; // Has no interceptors, so a retry can't loop.

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final String? token = await _tokens.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  // GraphQL servers usually send a 401 inside a 200 answer. Turn it into a
  // normal 401, so that onError refreshes the token.
  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (response.data case {'errors': [{'extensions': {'code': 'UNAUTHENTICATED'}}, ...]}) {
      return handler.reject(
        DioException.badResponse(
          statusCode: 401,
          requestOptions: response.requestOptions,
          response: response..statusCode = 401,
        ),
        true, // Go on to onError.
      );
    }
    handler.next(response);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final RequestOptions request = err.requestOptions;
    final Object? sentToken = request.headers['Authorization'];
    // Without a token there is nothing to refresh, for example at sign-in.
    if (err.response?.statusCode != 401 || sentToken == null) return handler.next(err);

    // Requests that fail together arrive here one by one. Only the first one
    // refreshes; the others find a new token.
    final String? token = await _tokens.accessToken;
    final bool alreadyRefreshed = token != null && sentToken != 'Bearer $token';
    if (!alreadyRefreshed && !await _tokens.refresh()) {
      return handler.reject(
        DioException(
          requestOptions: request,
          error: const ApiException.sessionExpiredException(),
        ),
      );
    }

    request.headers['Authorization'] = 'Bearer ${await _tokens.accessToken}';
    try {
      handler.resolve(await _retryDio.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
```

If your GraphQL server marks a lost session with another code, match that code in `onResponse`.

Dio can't send the same `FormData` twice. To retry uploads too, set `request.data` to a
`clone()` of it before the retry.

## GraphQL with Ferry

[Ferry](https://pub.dev/packages/ferry) generates a typed request class for each operation:

```yaml
dependencies:
  ferry: ^0.16.1
  gql_dio_link: ^2.0.0

dev_dependencies:
  ferry_generator: ^0.12.0
  build_runner: ^2.16.0
```

```graphql
# lib/graphql/get_todos.graphql
query GetTodos($page: Int!, $search: String) {
  todos(page: $page, search: $search) {
    id
    title
    completed
  }
}
```

Set up `build.yaml` as described in the
[Ferry code generation guide](https://ferrygraphql.com/docs/codegen), then run
`dart run build_runner build` to generate `GGetTodosReq` and `GGetTodosData`.

Build the client on a `DioLink`. GraphQL requests then use the same `Dio` as REST, and Simplex can
recognize a lost connection:

```dart
Client createGraphqlClient(Dio dio) => Client(
      link: DioLink('https://api.example.com/graphql', client: dio),
      cache: Cache(),
      defaultFetchPolicies: <OperationType, FetchPolicy>{
        OperationType.query: FetchPolicy.NetworkOnly,
      },
    );
```

Extend `SimplexGraphqlRemoteSource` and pass each request to `executeGraphqlApiCall`, which returns
the operation's data. The [README](../README.md#remote-sources) shows a query. A mutation works the
same way:

```dart
class AuthGraphqlSource extends SimplexGraphqlRemoteSource {
  AuthGraphqlSource(super.client);

  // Here a 401 means "wrong password", not "session lost".
  Future<Session> signIn(String email, String password) async {
    final GSignInData data = await executeGraphqlApiCall(
      GSignInReq((GSignInReqBuilder b) => b
        ..vars.email = email
        ..vars.password = password),
      notifyAuthErrors: false,
    );
    return Session(accessToken: data.signIn.accessToken);
  }
}
```

### GraphQL errors

Simplex reads the first GraphQL error. It finds a 401 or 403 in any of these places, in this order:

| Place | Sent by |
|---|---|
| `extensions.originalError.statusCode`, or `extensions.response.statusCode` | NestJS. The name changed in `@nestjs/apollo` 11.0.2 |
| `extensions.code`: `UNAUTHENTICATED` is a 401, `FORBIDDEN` is a 403 | Apollo, and servers that follow its codes |
| The HTTP status of the answer | A server or gateway that rejects the request itself |

For example, this answer has HTTP status 200 and is a 401:

```json
{
  "errors": [
    {
      "message": "Unauthorized",
      "extensions": {
        "code": "UNAUTHENTICATED",
        "originalError": { "statusCode": 401, "message": "Token expired", "code": "TOKEN_EXPIRED" }
      }
    }
  ]
}
```

| Situation | `ApiException` | Message |
|---|---|---|
| 401 | `unAuthorizedException` | From `originalError`, `response` or the JSON body, then the GraphQL error's `message` |
| 403 | `forbiddenException` | The same |
| Any other error with `originalError` or `response` | `serverException` | The GraphQL error's `message` |
| Any other GraphQL error | `serverException` | "Server Error", because its message can hold internal details |
| Any other HTTP error status, without a GraphQL error | `serverException` | From the JSON body, as for REST |
| A timeout, no connection, or an interceptor that rejects with an `ApiException` | The same as for REST | |

The code comes from the same place as the message, and otherwise from `extensions.code`. Switch on
`error.code` to tell errors apart.

A 401, a 403 and an expired session send the same events on `SimplexAuthEventBus` as REST calls do.

## Supabase

Initialize it once, before `runApp`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SimplexSupabase.initialize(
    url: 'https://your-project.supabase.co',
    publishableKey: 'your-publishable-key',
    // Optional: log each request. Credential headers are logged as <redacted>.
    httpClient: kDebugMode ? SupabaseLoggerClient() : null,
  );

  runApp(const App());
}
```

Extend `SimplexSupabaseRemoteSource` and wrap each operation in `executeSupabaseCall`. The
[README](../README.md#remote-sources) shows a paged query. These are the other kinds of call:

```dart
class WorkspaceSupabaseSource extends SimplexSupabaseRemoteSource {
  WorkspaceSupabaseSource() : super(SimplexSupabase.client);

  // Insert, and return the new row.
  Future<Todo> createTodo(String title) => executeSupabaseCall(() async {
        final Map<String, dynamic> row = await supabaseClient
            .from('todos')
            .insert(<String, dynamic>{'title': title, 'completed': false})
            .select()
            .single();
        return Todo.fromJson(row);
      });

  // Delete.
  Future<void> deleteTodo(String id) => executeSupabaseCall(() async {
        await supabaseClient.from('todos').delete().eq('id', id);
      });

  // Postgres function.
  Future<int> countOpenTodos() =>
      executeSupabaseCall(() async => await supabaseClient.rpc<int>('count_open_todos'));

  // Storage upload.
  Future<String> uploadAttachment(String path, Uint8List bytes) => executeSupabaseCall(() async {
        await supabaseClient.storage.from('attachments').uploadBinary(path, bytes);
        return supabaseClient.storage.from('attachments').getPublicUrl(path);
      });

  // Edge Function.
  Future<String> summarize(String todoId) => executeSupabaseCall(() async {
        final FunctionResponse response = await supabaseClient.functions.invoke(
          'summarize-todo',
          body: <String, dynamic>{'id': todoId},
        );
        return (response.data as Map<String, dynamic>)['summary'] as String;
      });

  // Wrong credentials are an expected answer, not a lost session.
  Future<void> signIn(String email, String password) => executeSupabaseCall(
        () async {
          await supabaseClient.auth.signInWithPassword(email: email, password: password);
        },
        notifyAuthErrors: false,
      );
}
```

### Supabase errors

| Supabase error | `unAuthorizedException` for | `forbiddenException` for | `error.code` |
|---|---|---|---|
| `PostgrestException` | `401`, `PGRST301`, `PGRST302` | `403` | `code`, such as `23505` |
| `AuthException` | 401, or a message with "expired" or "invalid_grant" | 403 | `code`, such as `invalid_credentials` |
| `StorageException` | 401 | 403 | `error` |
| `FunctionException` | 401 | 403 | The code in the function's JSON body |

Everything else becomes a `serverException`, including a lost connection.
