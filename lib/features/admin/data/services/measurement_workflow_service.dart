import 'package:cloud_functions/cloud_functions.dart';

class MeasurementWorkflowService {
  final FirebaseFunctions _functions;

  MeasurementWorkflowService({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instance;

  Future<void> verifyMeasurement(String measurementId) async {
    await _call('verifyDamMeasurement', {'measurementId': measurementId});
  }

  Future<void> rejectMeasurement({
    required String measurementId,
    required String reason,
  }) async {
    await _call('rejectDamMeasurement', {
      'measurementId': measurementId,
      'reason': reason,
    });
  }

  Future<void> publishMeasurement(String measurementId) async {
    await _call('publishDamMeasurement', {'measurementId': measurementId});
  }

  Future<void> _call(String functionName, Map<String, dynamic> data) async {
    try {
      final callable = _functions.httpsCallable(functionName);
      await callable.call(data);
    } on FirebaseFunctionsException catch (error) {
      throw Exception(error.message ?? 'The requested operation failed.');
    } catch (error) {
      throw Exception('Unable to complete the operation: $error');
    }
  }
}
