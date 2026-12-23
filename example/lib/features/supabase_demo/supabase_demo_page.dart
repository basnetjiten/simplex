import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:simplex_flutter/simplex_extensions.dart';
import 'package:simplex_flutter/simplex_forms.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_query.dart';
import 'package:simplex_flutter/simplex_ui.dart';

import '../../core/widgets/paged_list_view.dart';
import 'cubit/supabase_demo_cubit.dart';
import 'cubit/supabase_demo_state.dart';
import 'data/todo_model.dart';
import 'data/todo_repository.dart';
import 'data/todo_supabase_source.dart';

String _todoId(TodoModel todo) => '${todo.id}';

class SupabaseDemoPage extends StatelessWidget {
  const SupabaseDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = TodoRepository(TodoSupabaseSource());

    return MultiBlocProvider(
      providers: [
        BlocProvider<SupabaseDemoCubit>(create: (_) => SupabaseDemoCubit(repo)),
        BlocProvider<QueryFilterBloc>(create: (_) => QueryFilterBloc()),
        BlocProvider<PagingCubit<int, TodoModel>>(
          create: (_) => PagingCubit<int, TodoModel>(
            initialKey: 0,
            useCache: true,
            cacheKey: 'todos',
            itemId: _todoId,
            fetchFn: (page, search) async {
              final result = await repo.getTodos(page: page, search: search);
              return result.fold(
                (error) =>
                    throw error.mapErrorMessage((String message) => message),
                (todos) => (
                  todos,
                  todos.length == TodoSupabaseSource.pageSize ? page + 1 : null,
                ),
              );
            },
          )..fetchNext(),
        ),
      ],
      child: const _SupabaseDemoView(),
    );
  }
}

class _SupabaseDemoView extends StatefulWidget {
  const _SupabaseDemoView();

  @override
  State<_SupabaseDemoView> createState() => _SupabaseDemoViewState();
}

class _SupabaseDemoViewState extends State<_SupabaseDemoView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggle(TodoModel todo) async {
    final updated = await context.read<SupabaseDemoCubit>().toggleTodo(todo);
    if (updated == null || !mounted) return;
    context.read<PagingCubit<int, TodoModel>>().updateItem(
      id: _todoId(todo),
      updatedItem: updated,
      getId: _todoId,
    );
  }

  Future<void> _delete(TodoModel todo) async {
    final deleted = await context.read<SupabaseDemoCubit>().deleteTodo(
      todo.id!,
    );
    if (!deleted || !mounted) return;
    context.read<PagingCubit<int, TodoModel>>().deleteItem(
      id: _todoId(todo),
      getId: _todoId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<QueryFilterBloc, QueryFilterState>(
          listener: (ctx, state) =>
              ctx.read<PagingCubit<int, TodoModel>>().changeSearch(state.query),
        ),
        BlocListener<SupabaseDemoCubit, SupabaseDemoState>(
          listener: (ctx, state) {
            state.createStatus.maybeWhen(
              success: (message) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(message ?? 'Todo created!'),
                    backgroundColor: Colors.green,
                  ),
                );
                ctx.read<PagingCubit<int, TodoModel>>().refresh();
              },
              error: (error) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(error ?? 'Error creating todo'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              orElse: () {},
            );
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Supabase Demo'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search todos...',
                  hintStyle: const TextStyle(color: Colors.white60),
                  border: InputBorder.none,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  prefixIcon: const Icon(Icons.search, color: Colors.white60),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (_, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.white60,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              context
                                  .read<QueryFilterBloc>()
                                  .onSearchOrFilterChange(null);
                            },
                          ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 0,
                    horizontal: 16,
                  ),
                ),
                onChanged: (value) {
                  context.read<QueryFilterBloc>().onSearchOrFilterChange(
                    value.trim(),
                  );
                },
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showCreateTodoSheet(context),
          child: const Icon(Icons.add),
        ),
        body: PagedListView<int, TodoModel>(
          emptyText: 'No todos found.',
          itemBuilder: (context, todo) => _TodoCard(
            todo: todo,
            onToggle: () => _toggle(todo),
            onDelete: () => _delete(todo),
          ),
        ),
      ),
    );
  }

  void _showCreateTodoSheet(BuildContext context) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return BlocProvider.value(
          value: context.read<SupabaseDemoCubit>(),
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 24,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Create New Todo',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SimplexFormField(
                  controller: titleController,
                  labelText: 'Title',
                  hintText: 'Enter todo title',
                ),
                const SizedBox(height: 12),
                SimplexFormField(
                  controller: descController,
                  labelText: 'Description',
                  hintText: 'Enter todo description (optional)',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                BlocBuilder<SupabaseDemoCubit, SupabaseDemoState>(
                  builder: (ctx, state) {
                    final isLoading = state.createStatus.maybeWhen(
                      loading: () => true,
                      orElse: () => false,
                    );
                    return ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              final title = titleController.text.trim();
                              if (title.isEmpty) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Title is required'),
                                  ),
                                );
                                return;
                              }
                              ctx.read<SupabaseDemoCubit>().createTodo(
                                title: title,
                                description: descController.text.trim().isEmpty
                                    ? null
                                    : descController.text.trim(),
                              );
                            },
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Submit'),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodoCard extends StatelessWidget {
  final TodoModel todo;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _TodoCard({
    required this.todo,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Checkbox(
          value: todo.completed,
          onChanged: (_) => onToggle(),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        title: Text(
          todo.title,
          style: TextStyle(
            decoration: todo.completed ? TextDecoration.lineThrough : null,
            color: todo.completed
                ? colorScheme.onSurfaceVariant
                : colorScheme.onSurface,
          ),
        ),
        subtitle: todo.description != null && todo.description!.isNotEmpty
            ? Text(
                todo.description!,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  decoration: todo.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: IconButton(
          icon: Icon(Icons.delete_outline, color: colorScheme.error),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
