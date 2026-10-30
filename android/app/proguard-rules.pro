# Kept for when release minify is turned back on. shared_preferences_android
# uses Dart JNI against Kotlin suspend methods; R8 must not rename the
# Continuation type that appears in those method descriptors.
-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*

-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class androidx.datastore.** { *; }
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
}

-keep class kotlin.coroutines.** { *; }
-keep class kotlinx.coroutines.** { *; }

-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class androidx.security.crypto.** { *; }
-keep class com.google.crypto.tink.** { *; }

-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-keep class com.google.android.libraries.barhopper.** { *; }

-dontwarn com.google.android.gms.metadata.**
-dontwarn com.google.crypto.tink.**
