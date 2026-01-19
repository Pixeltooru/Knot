# Add project specific ProGuard rules here.
# By default, the flags in this file are appended to flags specified
# in /usr/local/Cellar/android-sdk/24.3.3/tools/proguard/proguard-android.txt

## Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn io.flutter.embedding.**

## WebRTC
-keep class org.webrtc.** { *; }
-dontwarn org.webrtc.**

## Dio HTTP client
-keep class com.squareup.okhttp3.** { *; }
-dontwarn com.squareup.okhttp3.**
-dontwarn okio.**

## WebSocket
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }
-dontwarn okhttp3.**

## Encryption libraries
-keep class org.bouncycastle.** { *; }
-dontwarn org.bouncycastle.**

## Kotlin
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**
-keepclassmembers class **$WhenMappings {
    <fields>;
}
-keepclassmembers class kotlin.Metadata {
    public <methods>;
}

## AndroidX
-keep class androidx.** { *; }
-keep interface androidx.** { *; }
-dontwarn androidx.**

## Gson (if used)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class com.google.gson.** { *; }

## General
-keepattributes SourceFile,LineNumberTable
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions

## Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

## Keep custom application class
-keep class com.pixeltoo.ru.mvp.MvpApplication { *; }
-keep class com.pixeltoo.ru.mvp.MainActivity { *; }

## Prevent crashes from reflection
-keepattributes InnerClasses
-keep class **.R$* { *; }

## Background services
-keep class * extends android.app.Service
-keep class * extends android.content.BroadcastReceiver

## Permissions
-keep class androidx.core.app.ActivityCompat { *; }

## Apache Tika (file picker metadata)
-dontwarn org.apache.tika.**
-dontwarn javax.xml.stream.**
-keep class org.apache.tika.** { *; }
-keep class javax.xml.** { *; }

## Flutter InAppWebView
-keep class com.pichillilorenzo.flutter_inappwebview.** { *; }
-keep class com.pichillilorenzo.flutter_inappwebview_android.** { *; }
-dontwarn com.pichillilorenzo.flutter_inappwebview.**
-dontwarn com.pichillilorenzo.flutter_inappwebview_android.**

## WebView
-keep class android.webkit.** { *; }
-dontwarn android.webkit.**
