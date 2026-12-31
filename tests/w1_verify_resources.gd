extends SceneTree

## 《太虚问道》W1-r3 资源完整性检查
## 检查关键脚本、场景、主题和中文字体是否存在且能够加载。

const RESOURCE_PATHS := PackedStringArray([
	"res://assets/fonts/NotoSerifCJKsc-Regular.otf",
	"res://ui/theme/ink_theme.tres",
	"res://ui/components/WebViewportGuard.gd",
	"res://ui/components/WebViewportGuard.tscn",
	"res://scenes/WebTest.gd",
	"res://scenes/WebTest.tscn",
])

func _initialize() -> void:
	var failed := false

	print("")
	print("========== W1-r3 资源检查开始 ==========")

	for path in RESOURCE_PATHS:
		if not FileAccess.file_exists(path):
			push_error("资源不存在：" + path)
			failed = true
			continue

		var resource: Resource = ResourceLoader.load(path)

		if resource == null:
			push_error("资源加载失败：" + path)
			failed = true
		else:
			print("[通过] ", path)

	print("========== W1-r3 资源检查结束 ==========")

	if failed:
		print("检查结果：存在问题，请查看错误信息。")
		quit(1)
	else:
		print("检查结果：全部资源加载成功。")
		quit(0)
