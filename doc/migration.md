# Migration

## 0.1.0 to the next release

GraphQL calls now send an event on `SimplexAuthEventBus` for every 401 and 403, in
[whichever form](networking.md#graphql-errors) the server sends it. Before, only errors with
`extensions.response` did. If your app uses GraphQL, check that:

- Sign-in calls pass `notifyAuthErrors: false`.
- Your listener signs out on a 403 only for codes that mean a blocked account, as in
  [Signing out when the session ends](errors_and_sessions.md#signing-out-when-the-session-ends).
- An expired token is refreshed even when the 401 comes inside a 200 answer. The interceptor in
  [Refreshing tokens](networking.md#refreshing-tokens) does this in `onResponse`.

## 0.0.9 to 0.1.0

- **New package name.** Depend on `simplex_flutter: ^0.1.0` instead of `simplex`, and replace
  `package:simplex/` with `package:simplex_flutter/` in every import.
- **Flutter 3.50.3 and Dart 3.14.3** are now required.
- **Material comes from `material_ui`.** Add `material_ui` to your dependencies and import
  `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`, so your widget
  and theme types match Simplex's.

## 0.0.8 to 0.0.9

- `ApiException.serverException`, `unAuthorizedException` and `forbiddenException`, and
  `AppError.serverError`, `unAuthorized` and `unAuthenticated`, take an optional `code`. Their
  `when`/`maybeWhen` callbacks get the extra argument, for example
  `serverError: (String message, String? code) => ...`. Code that creates these errors compiles
  unchanged.
- A 401 or an expired session is now `AppError.unAuthenticated`, and a 403 is
  `AppError.unAuthorized`. Before, all three were `unAuthorized`. Both keep the server's message.
- `error.mapErrorMessage((String message) => message)` works for every case and needs no change.

## 0.0.7 to 0.0.8

- `PagingState.pages` (a list of lists) is now `PagingState.items` (a flat list), and
  `PagingState.keys` is replaced by `initialKey` and `nextKey`. `prependItem`, `appendItem`,
  `deleteItem` and `updateItem` work on `items`.
- 401 and 403 REST responses are now published on `SimplexAuthEventBus`, as GraphQL and Supabase
  already were. If your Dio interceptor publishes its own event after a failed refresh, remove it,
  and pass `notifyAuthErrors: false` to sign-in calls.
- Any 2xx status is a success. Before, anything but 200 threw.
- A non-`AppError` thrown inside `handleAPICall` or `onSuccess` now emits the failure state.
- Connection errors map to `ApiException.network()` instead of a timeout.
