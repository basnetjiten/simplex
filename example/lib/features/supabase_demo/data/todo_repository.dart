import 'package:fpdart/fpdart.dart';
import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_errors.dart';

import 'todo_model.dart';
import 'todo_supabase_source.dart';

class TodoRepository extends SimplexBaseRepository {
  final TodoSupabaseSource _source;

  TodoRepository(this._source);

  Future<Either<AppError, List<TodoModel>>> getTodos({
    required int page,
    String? search,
  }) => processApiCall<List<TodoModel>, List<TodoModel>>(
    call: _source.getTodos(page: page, search: search),
    onSuccess: (data) => data,
  );

  Future<Either<AppError, TodoModel>> createTodo({
    required String title,
    String? description,
  }) => processApiCall<TodoModel, TodoModel>(
    call: _source.createTodo(title: title, description: description),
    onSuccess: (data) => data,
  );

  Future<Either<AppError, TodoModel>> toggleTodo(TodoModel todo) =>
      processApiCall<TodoModel, TodoModel>(
        call: _source.updateTodo(id: todo.id!, completed: !todo.completed),
        onSuccess: (data) => data,
      );

  Future<Either<AppError, void>> deleteTodo(int id) =>
      processApiCall<void, void>(
        call: _source.deleteTodo(id),
        onSuccess: (_) {},
      );
}
