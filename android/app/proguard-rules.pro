# Picked up by the Flutter Gradle plugin for release builds (R8 is on, in full
# mode under AGP 8). Flutter's own rules carry nothing for Gson.

## flutter_local_notifications → Gson
# The plugin persists every scheduled notification as JSON through
# `new TypeToken<ArrayList<NotificationDetails>>() {}` (zonedSchedule, cancel,
# the boot re-arm). R8 full mode strips the generic signature off that
# anonymous subclass unless it is kept, Gson then throws "Missing type
# parameter", and the Dart side swallows it — the reminder is simply never
# armed. Rules as the plugin's README asks for (its example app's
# proguard-rules.pro); harmless if a newer Gson with its own rules is resolved.
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
