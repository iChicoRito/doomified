# Keep JNA classes, native methods, and Structure fields used by UniFFI
-keep class com.sun.jna.** { *; }
-keep class * implements com.sun.jna.** { *; }
-keepclassmembers class * extends com.sun.jna.Structure {
    public <fields>;
}
-dontwarn java.awt.**
-dontwarn com.sun.jna.**

# Keep generated UniFFI Kotlin bindings and Rust FFI structs
-keep class uniffi.doomscroll_core.** { *; }
