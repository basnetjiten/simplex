## 0.2.0

* Breaking: GraphQL calls send an auth event for every 401, 403 and expired session, as REST calls do. Before, only an error with `extensions.response` did. Now `extensions.originalError` (NestJS, since `@nestjs/apollo` 11.0.2), the Apollo codes `UNAUTHENTICATED` and `FORBIDDEN`, an HTTP 401 or 403, and an `ApiException` from a Dio interceptor (such as a failed token refresh) do too. Pass `notifyAuthErrors: false` to GraphQL sign-in calls; see `doc/migration.md`.
* Feat: `PagingCubit(itemId:)` skips the items of a next page that are already in the list, such as rows pushed down by a new one.
* Feat: with `useCache`, clearing the search in `PagingCubit` shows the cached first page while the list reloads.
* Fix: a GraphQL timeout is `ApiException.timeOut`, and a GraphQL call that fails with an HTTP error keeps the server's message and code. Before, both were a "Server Error" without a code.
* Fix: `prependItem`, `updateItem` and `deleteItem` change the cached first page too. Before, a reopened list showed the old items until it reloaded.
* Fix: `PagingCubit.fetchNext` loads the next page after an empty page that has a next key, instead of the first page again.
* Fix: an item added before the first load no longer stops `PagingCubit.fetchNext` from loading.
* Fix: `fetchNext`, `refresh` and `changeSearch` do nothing on a closed `PagingCubit`, instead of throwing.
* Docs: shorter README with a quick start you can paste and run, and new guides in `doc/` for networking, errors and sessions, pagination, forms and migration.

## 0.1.0

* Breaking: the package is now published on pub.dev as `simplex_flutter`. Replace `package:simplex/` imports with `package:simplex_flutter/` and depend on `simplex_flutter: ^0.1.0`.
* Feat: `package:simplex_flutter/simplex_flutter.dart` exports every entry point.
* Chore: tested on Flutter 3.50.3 with the latest dependency versions the constraints allow; the example app's iOS deployment target is now 15.0.
* Feat: add `SimplexTextField`, a customizable `TextField` with OFTA, IFTA, NTCH and HINT label styles. IFTA is the default; the widget is exported from `simplex_ui.dart`.
* Chore: align `cached_network_image` and `shimmer` with standalone `material_ui`, update `build_runner` to 2.17.2, constrain the `gql_exec` test dependency, and remove unused direct dependencies.
* Breaking: require Flutter 3.50.3 and Dart 3.14.3; migrate Material widgets to `material_ui`. Apps consuming Simplex must migrate their own Material imports and add `material_ui` to keep widget and theme types compatible. See the README for details.
* Chore: update the example Android toolchain to AGP 9.3.1 and Gradle 9.5.0, and refresh its Android plugin lock to a KGP-compatible version.
* Chore: update Freezed and JSON code generation for Dart 3.14, and regenerate the checked-in sources.

## 0.0.9

* Feat: error codes. `ApiException` and `AppError` keep the backend's code (`error.code`), read from REST bodies (`code`, `error.code`, `errorCode`, `error_code`, see `restErrorCode`), GraphQL `extensions`, and Supabase Postgrest/Auth/Storage/Edge Function errors. `AuthEvent.code` carries it too.
* Feat: `handleAPICall(onError:)` maps the whole `AppError` to a state, for states that depend on the error code. `onFailure` is now optional when `onError` is given.
* Feat: `SimplexAppLogger.logger` can be replaced (another printer, output or filter, or a recording output in tests); `SimplexAppLogger.defaultLogger()` builds the original. New entry point `package:simplex/simplex_logging.dart`.
* Feat: `SimplexCachedNetworkImage(cacheManager:)` for a custom cache configuration.
* Feat: `PagingCancelToken`, the type of `PagingState.cancelToken`, is exported from `simplex_paging.dart`.
* Feat: `Env.instance.isInitialized`.
* Fix: Edge Function errors (`FunctionException`) map to the right `ApiException` with the function's message and code, instead of `toString()`.
* Fix: `SupabaseLoggerClient` no longer writes credentials to the log. `Authorization`, `apikey`, `x-api-key`, `Cookie`, `Set-Cookie` and `Proxy-Authorization` are logged as `<redacted>` (see `redactHeaders`). Request ids count up per client instead of reusing the clock.
* Fix: `SimplexCachedNetworkImage.placeholderWidget` is shown while the image loads; it was ignored.
* Fix: `SimplexFormField` with `obscureText: true` or a `visiblePassword` keyboard defaults to one line. Before, it failed `TextFormField`'s "Obscured fields cannot be multiline" assert unless `maxLines: 1` was passed.
* Fix: `SimplexFormField` dismisses the keyboard with `unfocus()` instead of focusing a new `FocusNode` that was never disposed. `passwordIcon`, `passwordObscureIcon`, `passwordIconSize` and `errorFontSize` now take effect.
* Fix: reading `Env` before `initEnv` throws a `StateError` that names the fix, instead of a `LateInitializationError`.
* Breaking: the `serverException`, `unAuthorizedException`, `forbiddenException`, `serverError`, `unAuthorized` and `unAuthenticated` cases take an optional `code`, which adds arguments to their `when`/`maybeWhen` callbacks.
* Breaking: a 401 or an expired session maps to `AppError.unAuthenticated` (was `unAuthorized`); a 403 stays `AppError.unAuthorized`. Both keep the server message.
* Chore: tests cover 98.5% of the library's lines (31% before). The example app builds again and shows REST, paging, forms and Supabase; generated files and build output are no longer tracked.

## 0.0.8

* Feat: REST 401/403 and session-expired errors are published on `SimplexAuthEventBus`, like GraphQL and Supabase. `AuthErrorInterceptor.intercept` is the shared mapping.
* Feat: `notifyAuthErrors` on `executeRestApiCall`, `executeGraphqlApiCall` and `executeSupabaseCall`, for calls where a 401/403 is an expected answer (sign-in).
* Feat: `PagingCubit(cacheKey:)` keeps two lists of the same cubit type apart in the cache.
* Fix: REST treats any 2xx as success (201, 204); an empty body reaches `onResponse` as an empty map.
* Fix: REST error messages are read from `Message`, `message` (string or list), `error.message`, `detail` or `title`. A non-JSON error body (an HTML proxy page) no longer throws a `TypeError`.
* Fix: an `ApiException` that a Dio interceptor rejects with is thrown unchanged instead of becoming "Unknown Error".
* Fix: REST connection errors map to `ApiException.network()`, not a timeout.
* Fix: `handleAPICall` emits `onFailure` when the call or `onSuccess` throws something other than `AppError`, instead of leaving the UI loading. An `AppError` with no `onInvalid` falls back to `onFailure`. Nothing is emitted after the cubit closes.
* Fix: `processApiCall` also catches `Error` (for example a `TypeError` in a parser) and returns `AppError.serverError`.
* Fix: with `useCache: true`, the first `fetchNext()` after the cached page is shown reloads the first page instead of loading page 2.
* Breaking: `PagingState.pages`/`keys` are replaced by a flat `items` list with `initialKey`/`nextKey` (see the README migration guide).

## 0.0.5
* Fix:  Remove tight coupling of States on Success and Failure method

## 0.0.4

* Fix:  Base Bloc and cubit support
* Feat: Add custom form field support

## 0.0.3

* Fix: Add Base Bloc support

## 0.0.2

* Fix: Add Form Configs

## 0.0.1

* Feat: Customizable TextFormField
* Feat: Form field configuration


