# ============================================================
# MOBI - Règles ProGuard / R8 pour Android Release
# ============================================================

# Flutter & Coroutines
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Supabase & GoTrue / Postgrest / Realtime
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Modèles JSON sérialisables
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Image & Video Compress
-dontwarn com.yalantis.ucrop.**
-keep class com.yalantis.ucrop.** { *; }

# Connectivity Plus
-dontwarn dev.fluttercommunity.plus.connectivity.**
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# Geolocator
-dontwarn com.baseflow.geolocator.**
-keep class com.baseflow.geolocator.** { *; }
