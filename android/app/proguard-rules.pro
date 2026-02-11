# ProGuard rules for ShambaAR

# Keep ARCore classes
-keep class com.google.ar.core.** { *; }
-dontwarn com.google.ar.core.**

# Ignore missing Sceneform classes (not used in production)
-dontwarn com.google.ar.sceneform.**
-dontwarn com.google.devtools.build.android.desugar.runtime.**

# Ignore missing Google Play Core classes (split APKs not used)
-dontwarn com.google.android.play.core.**

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Flutter plugin classes
-keep class io.flutter.** { *; }
-keep class com.shamba.ar.** { *; }

# Keep AR-related annotations
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses

# Apache Commons Math (used for drift detection)
-keep class org.apache.commons.math3.** { *; }
-dontwarn org.apache.commons.math3.**

# Keep Kotlin metadata
-keep class kotlin.Metadata { *; }
