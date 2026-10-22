# Flutter's Gradle plugin keeps the embedding. These rules cover release
# shrinking for plugins that reference optional Google libraries.
-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*
-dontwarn com.google.android.gms.metadata.**
