import 'package:flutter/foundation.dart';

import '../../data/repositories/insight_repository.dart';
import '../../domain/models/insight.dart';

/// ViewModel layar Insight: memuat tips dan menyajikan peringatan.
class InsightViewModel extends ChangeNotifier {
  InsightViewModel({required this.insight}) {
    insight.addListener(_dariRepository);
  }

  final InsightRepository insight;

  bool isLoading = false;
  String? error;
  bool _disposed = false;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await insight.muat();
    } catch (_) {
      error = 'Kabar usaha tidak bisa diambil. Coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Peringatan yang perlu ditindak (penting dan perhatian).
  List<Insight> get perluPerhatian => insight.peringatan
      .where((i) => i.tingkat != TingkatInsight.info)
      .toList();

  /// Kabar ringan dari data usaha (mis. omzet naik, panduan memulai).
  List<Insight> get kabar => insight.peringatan
      .where((i) => i.tingkat == TingkatInsight.info)
      .toList();

  List<Insight> get tips => insight.tips;

  void _dariRepository() => notifyListeners();

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    insight.removeListener(_dariRepository);
    super.dispose();
  }
}