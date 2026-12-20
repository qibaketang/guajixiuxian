class_name ScenePaths
## 【场景路径登记表】所有场景文件的路径只在这里写一次。
##
## 为什么不直接在代码里写 "res://features/battle/battle.tscn"：
## 字符串写错了 Godot 不会马上报错，要运行到那一行才崩，很难排查。
## 集中登记后改路径只改这里，而且写错名字时编辑器会立刻画红线提示。


# ---------- 流程场景（游戏从头到尾经过的四个页面） ----------

## 启动页：游戏最先运行的地方，只做初始化
const BOOT: String = "res://features/boot/boot.tscn"

## 加载页：显示进度条，预加载资源
const LOADING: String = "res://features/loading/loading.tscn"

## 主菜单：新游戏 / 继续 / 设置
const MAIN_MENU: String = "res://features/main_menu/main_menu.tscn"

## 游戏主场景：进入存档后常驻的框架，顶部资源条 + 中间功能区
const GAME_ROOT: String = "res://features/game_root/game_root.tscn"

## 回合战斗界面
const BATTLE: String = "res://features/battle/battle.tscn"


# ---------- 通用弹窗 ----------

## 确认弹窗：确定 / 取消
const CONFIRM_PANEL: String = "res://ui/panels/confirm_panel.tscn"
