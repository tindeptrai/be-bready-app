import '../../data/repositories/review_api_repository.dart';

/// Flush pending review events khi có mạng.
class SyncService {
  final ReviewApiRepository _reviewRepo;

  SyncService(this._reviewRepo);

  Future<void> sync() async {
    await _reviewRepo.flush();
  }
}
