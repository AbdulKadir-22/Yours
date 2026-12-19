import '../entities/task.dart';
import '../repositories/task_repository.dart';

class GenerateDailyReviewCandidates {
  const GenerateDailyReviewCandidates(this._repository);

  final TaskRepository _repository;

  Future<List<Task>> call({DateTime? now}) {
    return _repository.getUnfinishedDueTodayOrOverdue(now ?? DateTime.now());
  }
}

