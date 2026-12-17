import '../../domain/entities/visit.dart';
import '../../domain/entities/visit_page.dart';
import '../../domain/entities/visit_listing_option.dart';
import '../../domain/repositories/visit_repository.dart';
import '../sources/visit_api.dart';

class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl({VisitApi? api}) : _api = api ?? VisitApi();

  final VisitApi _api;

  @override
  Future<List<VisitListingOption>> getOwnerListings() => _api.getOwnerListings();

  @override
  Future<VisitPage> getVisits({
    required bool ownerMode,
    int page = 1,
    int perPage = 20,
    int? listingId,
    String? status,
    String? search,
    String? period,
    String? sort,
  }) => _api.getVisits(
    ownerMode: ownerMode,
    page: page,
    perPage: perPage,
    listingId: listingId,
    status: status,
    search: search,
    period: period,
    sort: sort,
  );

  @override
  Future<Visit> getVisit({required int id, required bool ownerMode}) =>
      _api.getVisit(id: id, ownerMode: ownerMode);

  @override
  Future<Visit> requestVisit({
    required int listingId,
    required DateTime requestedFor,
    String? message,
  }) => _api.requestVisit(
    listingId: listingId,
    requestedFor: requestedFor,
    message: message,
  );

  @override
  Future<Visit> acceptVisit(int id) => _api.acceptVisit(id);

  @override
  Future<Visit> rejectVisit(int id, {String? reason}) =>
      _api.rejectVisit(id, reason: reason);

  @override
  Future<Visit> confirmVisit({required int id, required bool ownerMode}) =>
      _api.confirmVisit(id: id, ownerMode: ownerMode);

  @override
  Future<Visit> proposeTime({
    required int id,
    required bool ownerMode,
    required DateTime proposedFor,
    String? reason,
  }) => _api.proposeTime(
    id: id,
    ownerMode: ownerMode,
    proposedFor: proposedFor,
    reason: reason,
  );

  @override
  Future<Visit> cancelVisit({
    required int id,
    required bool ownerMode,
    String? reason,
  }) => _api.cancelVisit(id: id, ownerMode: ownerMode, reason: reason);

  @override
  Future<Visit> completeVisit(
    int id, {
    required bool noShow,
    String? noShowBy,
    String? reason,
  }) => _api.completeVisit(
    id,
    noShow: noShow,
    noShowBy: noShowBy,
    reason: reason,
  );
}
