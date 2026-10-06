import '../../../External_services/AI Subsystem/ai_subsystem.dart';
import '../../repository/Command Repository/action_request.dart';
import '../../repository/Command Repository/action_result.dart';

/// Exchanges action requests and results with the AI-Based Speech and
/// Intent Recognition Subsystem (FR6.1, FR6.5).
class AiIntegrationService {
  final AiSubsystemExternal aiSubsystemExternal;

  AiIntegrationService(this.aiSubsystemExternal);

  /// Asks the AI subsystem to recognise [utterance]; `null` when it found no
  /// supported intent.
  Future<ActionRequest?> recognise(
    String utterance, {
    required String languageCode,
  }) async {
    final json = await aiSubsystemExternal.recognise(
      utterance,
      languageCode: languageCode,
    );
    return json == null ? null : ActionRequest.fromJson(json);
  }

  Future<void> reportResult(ActionResult result) =>
      aiSubsystemExternal.reportResult(result.toJson());
}
