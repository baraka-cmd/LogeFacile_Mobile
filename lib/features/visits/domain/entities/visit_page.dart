import 'visit.dart';

class VisitPage {
  const VisitPage({
    required this.visits,
    required this.currentPage,
    required this.lastPage,
    required this.hasMore,
    required this.total,
    this.counts = const {},
    this.statusCounts = const {},
  });

  final List<Visit> visits;
  final int currentPage;
  final int lastPage;
  final bool hasMore;
  final int total;
  final Map<String, int> counts;
  final Map<String, int> statusCounts;
}
