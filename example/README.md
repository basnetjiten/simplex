# simplex_example

A small app that shows the main parts of the `simplex` package:

- REST with `SimplexRestRemoteSource`, a repository and `PagingCubit` (Posts, from jsonplaceholder.typicode.com)
- one generic `PagedListView` for every `PagingCubit` list (Posts, Todos), in `lib/core/widgets/paged_list_view.dart`
- a searchable list (Countries)
- forms with `Field`, `FormMixin`, `BlocStatus` and `SimplexFormField` (Login, Register, Contact)
- `SimplexTextField` is also available for non-validating inputs, with OFTA, IFTA, NTCH and HINT label styles; IFTA is the default
- Supabase with `SimplexSupabaseRemoteSource` (Todos)

## Run

```sh
flutter pub get
flutter run
```

The Supabase demo needs a project with a `todos` table. Pass its URL and anon key at launch:

```sh
flutter run --dart-define=SUPABASE_URL=https://<project>.supabase.co --dart-define=SUPABASE_ANON_KEY=<anon-key>
```

Without them the other demos still work, and the Supabase screen explains how to enable it.
