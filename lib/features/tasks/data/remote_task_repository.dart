import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this._apiService);

  final TaskApiService _apiService;
  List<Task> _tasks = [];

  @override
  Future<List<Task>> getTasks() async {
    try {
      _tasks = await _apiService.getTasks();
      return List.unmodifiable(_tasks);
    } on DioException catch (error) {
      throw _toFailure(error);
    } on FormatException {
      throw const TaskFailure('La API devolvió datos inesperados.');
    }
  }

  TaskFailure _toFailure(DioException error) {
    debugPrint('Error HTTP: ${error.type} ${error.message}');
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const TaskFailure('El servidor tardó demasiado.');
    }
    final status = error.response?.statusCode;
    if (status != null) {
      return TaskFailure('La API respondió con HTTP $status.');
    }
    return const TaskFailure('Revisa tu conexión a internet.');
  }

  @override
  void save(Task task) {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _tasks[index] = task;
  }

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final response = await _apiService.createTask(title);
    final task = Task(
      id: response.id,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: response.userId,
    );
    _tasks = [..._tasks, task];
    return task;
  }

  @override
  Future<void> updateTask(Task task) async {
    await _apiService.updateTask(task);
    save(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    await _apiService.deleteTask(id);
    _tasks = _tasks.where((task) => task.id != id).toList();
  }
}
