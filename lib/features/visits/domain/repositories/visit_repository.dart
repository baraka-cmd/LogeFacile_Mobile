import '../entities/visit.dart';

abstract interface class VisitRepository {
  Future<VisitPage> getVisits({
    required bool ownerMode,
    int? listingId,
    int page = 1,
    int perPage = 20,
    String? search,
    String? category,
  });
  Future<Visit> getVisit({required int id, required bool ownerMode});
  Future<Visit> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  });
  Future<Visit> acceptVisit(int id);
  Future<Visit> rejectVisit(int id, {String? reason});
  Future<Visit> confirmVisit({required int id, required bool ownerMode});
  Future<Visit> declineProposal({required int id, required bool ownerMode, String? reason});
  Future<Visit> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  });
  Future<Visit> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  });
  Future<Visit> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  });
}
