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


