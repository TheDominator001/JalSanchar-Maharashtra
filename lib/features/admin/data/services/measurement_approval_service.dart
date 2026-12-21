import 'package:cloud_functions/cloud_functions.dart';

class MeasurementApprovalService {
  final FirebaseFunctions _functions;

  MeasurementApprovalService({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<void> verifyMeasurement({
    required String measurementId,
    String remarks = '',
  }) async {
    await _call('verifyDamMeasurement', measurementId, remarks);
  }

  Future<void> rejectMeasurement({
    required String measurementId,
    required String remarks,
  }) async {
    if (remarks.trim().length < 5) {
      throw ArgumentError(
        'Rejection reason must contain at least 5 characters.',
      );
    }

    await _call('rejectDamMeasurement', measurementId, remarks);
  }

  Future<void> publishMeasurement({
    required String measurementId,
    String remarks = '',
  }) async {
    await _call('publishDamMeasurement', measurementId, remarks);
  }

  Future<void> _call(
    String functionName,
    String measurementId,
    String remarks,
  ) async {
    try {
      final callable = _functions.httpsCallable(functionName);

      await callable.call({
        'measurementId': measurementId,
        'remarks': remarks.trim(),
      });
    } on FirebaseFunctionsException catch (error) {
      throw Exception(
        error.message ?? 'Measurement approval operation failed.',
      );
    }
  }
}
