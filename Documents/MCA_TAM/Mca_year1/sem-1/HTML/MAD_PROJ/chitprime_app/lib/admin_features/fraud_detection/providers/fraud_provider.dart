import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../data/models/notification_model.dart';

class FraudProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  List<FraudAlertModel> _alerts = [];
  bool _isLoading = false;

  List<FraudAlertModel> get alerts => _alerts;
  int get openAlerts => _alerts.where((a) => a.status == 'open').length;
  int get highAlerts => _alerts.where((a) => a.severity == 'high').length;
  int get mediumAlerts => _alerts.where((a) => a.severity == 'medium').length;
  int get lowAlerts => _alerts.where((a) => a.severity == 'low').length;
  bool get isLoading => _isLoading;

  Stream<List<FraudAlertModel>> alertsStream() => _db
      .collection('fraud_alerts')
      .orderBy('detectedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(FraudAlertModel.fromDoc).toList());

  Future<void> loadAlerts() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db.collection('fraud_alerts').orderBy('detectedAt', descending: true).get();
      _alerts = snap.docs.map(FraudAlertModel.fromDoc).toList();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  void updateFromStream(List<FraudAlertModel> alerts) {
    _alerts = alerts;
    notifyListeners();
  }

  Future<void> investigateAlert(String alertId) => updateAlertStatus(alertId, 'investigating');
  Future<void> resolveAlert(String alertId) => updateAlertStatus(alertId, 'resolved');

  Future<void> updateAlertStatus(String alertId, String status) async {
    await _db.collection('fraud_alerts').doc(alertId).update({'status': status, if (status == 'resolved') 'resolvedAt': FieldValue.serverTimestamp()});
    final idx = _alerts.indexWhere((a) => a.alertId == alertId);
    if (idx != -1) notifyListeners();
  }
}
