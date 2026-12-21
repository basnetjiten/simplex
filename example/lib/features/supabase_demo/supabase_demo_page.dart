import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:simplex_flutter/simplex_extensions.dart';
import 'package:simplex_flutter/simplex_forms.dart';
import 'package:simplex_flutter/simplex_paging.dart';
import 'package:simplex_flutter/simplex_ui.dart';

import 'cubit/supabase_demo_cubit.dart';
import 'cubit/supabase_demo_state.dart';
import 'data/todo_model.dart';
import 'data/todo_repository.dart';
import 'data/todo_supabase_source.dart';

class SupabaseDemoPage extends StatelessWidget {
  const SupabaseDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SupabaseDemoCubit>(
          create: (_) =>
              SupabaseDemoCubit(TodoRepository(TodoSupabaseSource())),
        ),
        BlocProvider<PagingCubit<int, TodoModel>>(
          create: (_) => PagingCubit<int, TodoModel>(
            initialKey: 0,
            fetchFn: (page, search) async {
              final repo = TodoRepository(TodoSupabaseSource());
              final result = await repo.getTodos(page: page, search: search);
              return result.fold(
                (error) => throw Exception(
                  error.mapErrorMessage((String message) => message),
                ),
                (todos) => (todos, todos.length >= 20 ? page + 1 : null),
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
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<PagingCubit<int, TodoModel>>().fetchNext();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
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
                                  .read<PagingCubit<int, TodoModel>>()
                                  .changeSearch(null);
                            },
                          ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 0,
                    horizontal: 16,
                  ),
                ),
                onChanged: (value) {
                  context.read<PagingCubit<int, TodoModel>>().changeSearch(
                    value.trim().isEmpty ? null : value.trim(),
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
        body:
            BlocBuilder<
              PagingCubit<int, TodoModel>,
              PagingState<int, TodoModel>
            >(
              builder: (context, state) {
                if (state.isLoading && state.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.error != null && state.items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.error?.toString() ?? 'Something went wrong',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context
                              .read<PagingCubit<int, TodoModel>>()
                              .refresh(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      context.read<PagingCubit<int, TodoModel>>().refresh(),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: state.items.length + (state.hasNextPage ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= state.items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      final todo = state.items[index];
                      return _TodoCard(
                        todo: todo,
                        onToggle: () =>
                            context.read<SupabaseDemoCubit>().toggleTodo(todo),
                        onDelete: () => context
                            .read<SupabaseDemoCubit>()
                            .deleteTodo(todo.id!),
                      );
                    },
                  ),
                );
              },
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
