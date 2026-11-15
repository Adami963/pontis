import 'package:pontis/src/contract/domain_contract.dart';

/// Pronunciation assessment service proxying requests through Supabase Edge Functions.
class AzurePronunciationAssessor {
  /// Supabase Edge Function proxy URL (never stores client Azure Speech credentials).
  final String _edgeFunctionEndpoint;

  /// Creates an [AzurePronunciationAssessor] proxying through [_edgeFunctionEndpoint].
  AzurePronunciationAssessor(this._edgeFunctionEndpoint);

  /// Assesses [audio] against the [referenceText] via the backend Edge Function proxy.
  PronunciationResult assess(Object audio, String referenceText) {
    _edgeFunctionEndpoint;
    throw UnimplementedError('Pending implementation.');
  }
}
