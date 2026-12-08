# Release shrinking (R8) rules.

# google_mlkit_text_recognition refers to the Chinese, Devanagari, Japanese
# and Korean recognisers, which this app does not include: Latin script
# covers English and Bahasa Melayu, and leaving them out keeps the APK small.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Voice and video calls (flutter_webrtc) use JNI: keep the WebRTC classes.
-keep class org.webrtc.** { *; }
-keep class com.cloudwebrtc.webrtc.** { *; }

# ClockChangedReceiver reschedules reminders through the notification
# plugin's own (non-public) methods, by reflection.
-keep class com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin { *; }
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
