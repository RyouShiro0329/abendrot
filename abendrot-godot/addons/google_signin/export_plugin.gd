@tool
extends EditorPlugin
## 匯出 Android 版時把 Google 登入外掛（bin/google-signin-release.aar）和它要的程式庫一起打包進去。
## AAR 由 android-plugin/ 用 Gradle 建出來（gradle -p android-plugin copyAar），不進倉庫；打包流程見 .github/workflows/android-apk.yml。
## 這個外掛要用 Gradle 打包（匯出設定 gradle_build/use_gradle_build=true）才會生效。

var _export: AndroidExport

func _enter_tree() -> void:
	_export = AndroidExport.new()
	add_export_plugin(_export)

func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null

class AndroidExport extends EditorExportPlugin:
	const AAR := "google_signin/bin/google-signin-release.aar"
	## 版本要和 android-plugin/build.gradle 一致
	const DEPS := ["androidx.credentials:credentials:1.3.0", "androidx.credentials:credentials-play-services-auth:1.3.0", "com.google.android.libraries.identity.googleid:googleid:1.1.1"]

	func _get_name() -> String:
		return "GoogleSignIn"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([AAR])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(DEPS)
