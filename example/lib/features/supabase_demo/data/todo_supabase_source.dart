import 'package:simplex_flutter/simplex_base.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'todo_model.dart';

class TodoSupabaseSource extends SimplexSupabaseRemoteSource {
  static const _table = 'todos';
  static const pageSize = 20;

  TodoSupabaseSource() : super(Supabase.instance.client);

  Future<List<TodoModel>> getTodos({required int page, String? search}) async {
    return executeSupabaseCall(() async {
      var query = supabaseClient.from(_table).select();
      if (search != null && search.isNotEmpty) {
        query = query.ilike('title', '%$search%');
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);
      return (response as List)
          .map((e) => TodoModel.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  Future<TodoModel> createTodo({
    required String title,
    String? description,
  }) async {
    return executeSupabaseCall(() async {
      final response = await supabaseClient
          .from(_table)
          .insert({
            'title': title,
            'description': description,
            'completed': false,
          })
          .select()
          .single();
      return TodoModel.fromJson(response);
    });
  }

  Future<TodoModel> updateTodo({
    required int id,
    required bool completed,
  }) async {
    return executeSupabaseCall(() async {
      final response = await supabaseClient
          .from(_table)
          .update({'completed': completed})
          .eq('id', id)
          .select()
          .single();
      return TodoModel.fromJson(response);
    });
  }

  Future<void> deleteTodo(int id) async {
    return executeSupabaseCall(() async {
      await supabaseClient.from(_table).delete().eq('id', id);
    });
  }
}
