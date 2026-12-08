import '../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../../Data_layer/repository/Safe Zone Repository/safe_zone_model.dart';
import 'Contact Management ViewModel/contact_form_viewmodel.dart';
import 'Messaging ViewModel/conversation_viewmodel.dart';
import 'Messaging ViewModel/messaging_viewmodel.dart';
import 'Safe Zone ViewModel/location_picker_viewmodel.dart';
import 'Safe Zone ViewModel/safe_zone_form_viewmodel.dart';
import 'Smart Reminder ViewModel/reminder_form_viewmodel.dart';

/// Makes the view models that live only as long as one screen (a form, a
/// conversation, the place picker). Views ask for them through this, so
/// they never depend on how the app is wired (AppDependencies implements
/// it and provides it in main.dart).
abstract interface class ViewModelFactory {
  ContactFormViewModel createContactFormViewModel({
    required String elderlyUserId,
    TrustedContact? existing,
    bool isInitialSetup = false,
  });

  ReminderFormViewModel createReminderFormViewModel({
    required String elderlyUserId,
    Reminder? existing,
    ReminderDraft? draft,
  });

  ConversationViewModel createConversationViewModel(Conversation conversation);

  /// Choosing a safe place on the map or by its address.
  LocationPickerViewModel createLocationPickerViewModel(FoundPlace? initial);

  SafeZoneFormViewModel createSafeZoneFormViewModel({
    required String elderlyUserId,
    required String defaultName,
    SafeZone? existing,
  });
}
