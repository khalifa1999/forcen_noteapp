import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/task.dart';

class TaskService {
  final SupabaseClient _client = Supabase.instance.client;
  final String _table = 'tasks';

  String get _userId {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception('Utilisateur non connecté');
    return uid;
  }

  Future<List<Task>> fetchTasks() async {
    final response = await _client
        .from(_table)
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => Task.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Task> createTask(String title, String body, String priority) async {
    final task = Task(
      id: '',
      title: title,
      body: body,
      priority: priority,
      userId: _userId,
      createdAt: DateTime.now(),
    );

    final response = await _client
        .from(_table)
        .insert(task.toInsertJson())
        .select()
        .single();

    return Task.fromJson(response);
  }

  Future<Task> updateTask(Task task) async {
    final response = await _client
        .from(_table)
        .update(task.toUpdateJson())
        .eq('id', task.id)
        .eq('user_id', _userId)
        .select()
        .single();

    return Task.fromJson(response);
  }

  Future<void> deleteTask(String id) async {
    await _client.from(_table).delete().eq('id', id).eq('user_id', _userId);
  }
}
