# 太虚问道 · 冷墨仙门主菜单验收分支

本分支仅用于安卓独立试玩；不是正式发布分支。Web 默认 W1 场景保持不变，Main.tscn、WebTest.tscn 与旧脚本均保留。

- 新入口 scenes/MainMenu.tscn 使用制作人确认的原画。
- GL Compatibility 实时着色器，远雾/深渊云雾/近雾、两处瀑布、剑修发梢与衣袂独立局部动态。
- 菜单四个可点击区域，键盘焦点可操作；设置内可关闭动效，退出有确认。角色创建/读档未接入，不写存档。
- 保留 16:9 画面，其他横屏比例适当留边，避免裁掉图中文字或触控区域。
- Android 试玩包名独立为 com.taixu.wendao.menu_preview，便于与已安装旧版本并存。
- 原画是当前验证用合成稿，文字与墨痕按钮未来可换为独立美术资产，当前原型保留原画视觉并叠加原生 Button 控件。

## 验证命令
```
godot --headless --editor --path . --quit
godot --headless --path . --script tests/w1_verify_resources.gd
godot --headless --path . --script tests/verify_main_menu.gd
godot --headless --path . --quit-after 30
```

图形实际加载、动画效果及触摸体验需在有图形设备的运行环境中验收。暂未进行正式合并或发布。
