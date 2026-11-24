# Preserve generics, annotations, and inner classes needed by Gson, Firebase, and plugins
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# Keep Flutter engine and plugin entry points
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Recall Android AppWidget & MainActivity bridge
-keep class com.recall.app.recall.MainActivity { *; }
-keep class com.recall.app.recall.RecallHomeWidgetProvider { *; }

# flutter_local_notifications + Gson serialization
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.stream.** { *; }

# Google Play Billing & Deferred Components
-keep class com.android.vending.billing.** { *; }
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**
-dontwarn com.google.android.play.core.**

# Google Mobile Ads (AdMob)
-keep class com.google.android.gms.ads.** { *; }
-keep public class com.google.android.gms.ads.internal.ClientApi { *; }

# Firebase & Firestore
-keep class com.google.firebase.** { *; }
-keep class com.google.firestore.** { *; }

# AndroidX WorkManager, Room & App Startup (prevents WorkDatabase_Impl R8 obfuscation crash)
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.sqlite.** { *; }
-keep class androidx.startup.** { *; }

-dontnote com.google.errorprone.annotations.**
