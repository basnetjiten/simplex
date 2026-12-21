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

  Future<void> toggleTodo(TodoModel todo) async {
    await handleAPICall<TodoModel>(
      call: _repository.toggleTodo(todo),
      onSuccess: (updatedTodo) => state,
      onFailure: (error) => state,
    );
  }

  Future<void> deleteTodo(int id) async {
    await handleAPICall<void>(
      call: _repository.deleteTodo(id),
      onSuccess: (_) => state,
      onFailure: (error) => state,
    );
  }

  void resetCreateStatus() {
    emit(state.copyWith(createStatus: const BlocStatus.initial()));
  }
}
