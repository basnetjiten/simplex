import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_forms.dart';

import '../data/todo_model.dart';
import '../data/todo_repository.dart';
import 'supabase_demo_state.dart';

class SupabaseDemoCubit extends SimplexCubit<SupabaseDemoState> {
  final TodoRepository _repository;

  SupabaseDemoCubit(this._repository) : super(const SupabaseDemoState());

  Future<void> createTodo({required String title, String? description}) async {
    emit(state.copyWith(createStatus: const BlocStatus.loading()));

    await handleAPICall<TodoModel>(
      call: _repository.createTodo(title: title, description: description),
      onSuccess: (todo) => state.copyWith(
        createStatus: BlocStatus.success(
          message: 'Todo "${todo.title}" created!',
        ),
      ),
      onFailure: (error) =>
          state.copyWith(createStatus: BlocStatus.error(error: error)),
    );
  }

  /// Returns the updated todo, or null when the call fails.
  Future<TodoModel?> toggleTodo(TodoModel todo) async {
    TodoModel? updated;
    await handleAPICall<TodoModel>(
      call: _repository.toggleTodo(todo),
      onSuccess: (updatedTodo) {
        updated = updatedTodo;
        return state;
      },
      onFailure: (error) => state,
    );
    return updated;
  }

  /// Returns whether the todo was deleted.
  Future<bool> deleteTodo(int id) async {
    bool deleted = false;
    await handleAPICall<void>(
      call: _repository.deleteTodo(id),
      onSuccess: (_) {
        deleted = true;
        return state;
      },
      onFailure: (error) => state,
    );
    return deleted;
  }

  void resetCreateStatus() {
    emit(state.copyWith(createStatus: const BlocStatus.initial()));
  }
}
