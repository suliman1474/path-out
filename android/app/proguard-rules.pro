# google_mobile_ads pulls WorkManager, which creates WorkDatabase_Impl by reflection.
# R8 full mode strips that constructor in release builds and the app crashes on launch.
-keep class * extends androidx.room.RoomDatabase
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.** { *; }
-keep class com.dexterous.** { *; }
