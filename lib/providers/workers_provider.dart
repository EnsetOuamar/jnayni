import 'package:flutter/foundation.dart';
import '../data/models/worker.dart';
import '../data/repositories/worker_repository.dart';

class WorkersProvider extends ChangeNotifier {
  WorkersProvider([WorkerRepository? repo]) : _repo = repo ?? WorkerRepository();
  final WorkerRepository _repo;

  List<Worker> _workers = [];
  bool _loading = true;

  List<Worker> get workers => List.unmodifiable(_workers);
  bool get loading => _loading;

  Future<void> load() async {
    _workers = await _repo.getAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> add(String name, String? phone) async {
    await _repo.add(Worker(
      name: name.trim(),
      phone: _clean(phone),
      createdAt: DateTime.now(),
    ));
    await load();
  }

  Future<void> update(Worker w, {required String name, String? phone}) async {
    await _repo.update(Worker(
      id: w.id,
      name: name.trim(),
      phone: _clean(phone),
      photoPath: w.photoPath,
      isActive: true,
      createdAt: w.createdAt,
    ));
    await load();
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    await load();
  }

  String? _clean(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
