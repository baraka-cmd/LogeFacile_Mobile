import 'dart:typed_data';
import 'package:flutter/foundation.dart';

import '../../data/models/participant_visit_dispute_model.dart';
import '../../data/sources/participant_visit_dispute_api.dart';

class ParticipantVisitDisputeProvider extends ChangeNotifier {
  final ParticipantVisitDisputeApi _api;
  ParticipantVisitDisputeProvider({ParticipantVisitDisputeApi? api})
      : _api = api ?? ParticipantVisitDisputeApi();

  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;
  List<ParticipantVisitDisputeModel> disputes = [];
  ParticipantVisitDisputeModel? selected;

  Future<void> loadForVisit(int visitId) async {
    isLoading = true; errorMessage = null; notifyListeners();
    try {
      final response = await _api.listForVisit(visitId);
      final data = response['data'] is List ? response['data'] as List : const [];
      disputes = data.whereType<Map>().map((e) =>
          ParticipantVisitDisputeModel.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (error) { errorMessage = error.toString(); }
    finally { isLoading = false; notifyListeners(); }
  }

  Future<int> create(int visitId, String category, String description) async {
    isSaving = true; errorMessage = null; notifyListeners();
    try {
      final response = await _api.create(visitId, category, description);
      final id = (response['data']?['id'] as num?)?.toInt();
      if (id == null) throw Exception('La réponse ne contient pas la référence du dossier.');
      await loadForVisit(visitId);
      return id;
    } catch (error) { errorMessage = error.toString(); rethrow; }
    finally { isSaving = false; notifyListeners(); }
  }

  Future<void> loadDetail(int disputeId) async {
    isLoading = true; errorMessage = null; selected = null; notifyListeners();
    try {
      final response = await _api.detail(disputeId);
      selected = ParticipantVisitDisputeModel.fromJson(Map<String, dynamic>.from(response['data'] as Map));
    } catch (error) { errorMessage = error.toString(); }
    finally { isLoading = false; notifyListeners(); }
  }

  Future<void> respond(int disputeId, int messageId, String body) async {
    isSaving = true; errorMessage = null; notifyListeners();
    try {
      await _api.respond(messageId, body);
      await loadDetail(disputeId);
    } catch (error) { errorMessage = error.toString(); rethrow; }
    finally { isSaving = false; notifyListeners(); }
  }

  Future<void> uploadEvidence(int disputeId, Uint8List bytes, String fileName) async {
    isSaving = true; errorMessage = null; notifyListeners();
    try {
      await _api.uploadEvidence(disputeId, bytes, fileName);
      await loadDetail(disputeId);
    } catch (error) { errorMessage = error.toString(); rethrow; }
    finally { isSaving = false; notifyListeners(); }
  }

  Future<void> openEvidence(int disputeId, int evidenceId, String name) =>
      _api.openEvidence(disputeId, evidenceId, name);
}
