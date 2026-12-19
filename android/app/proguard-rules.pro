# ML Kit text recognition only bundles the Latin model in this app, but its
# library references the optional Chinese / Devanagari / Japanese / Korean
# recogniser classes. R8 must not fail the release build over them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-dontwarn com.google.mlkit.vision.text.**
# Keep the ML Kit vision classes we actually use.
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.label.** { *; }
-keep class com.google.mlkit.vision.common.** { *; }
