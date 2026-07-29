# Flutter-specific ProGuard rules

# Keep Flutter wrapper classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Dart-registered native methods
-keep class com.aprendice.app.MainActivity { *; }

# Prevent stripping of Speech plugins
-keep class com.csdcorp.speech_to_text.** { *; }
-keep class com.tundralabs.flutter_tts.** { *; }

# Prevent stripping of sqflite
-keep class com.tekartik.sqflite.** { *; }

# Prevent stripping of connectivity_plus
-keep class dev.flutter.plus.** { *; }

# Prevent stripping of permission_handler
-keep class com.baseflow.permissionhandler.** { *; }

# Prevent stripping of record plugin
-keep class com.llfbandit.record.** { *; }

# Keep PDF/Printing classes
-keep class net.bitlet.** { *; }
-keep class com.tom-roush.pdfbox.** { *; }

# Keep UUID
-keep class java.util.UUID { *; }

# General Android optimizations
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.**
-keepattributes Signature
-keepattributes *Annotation*

# Play Core library (Flutter deferred components — not used but referenced)
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
