class_name ArtPaths
## 【美术资源路径登记表】所有图片、字体文件的路径只在这里写一次。
##
## 为什么要集中登记：路径字符串写错时 Godot 不会立刻报错，要等运行到那一行才出问题，
## 而且很难排查。集中在这里之后，改文件名只需要改这一处。
##
## 文件的存放位置和命名规则见 docs/美术资源规范.md。


# ---------- 背景 ----------
const BG_CAVE_MAIN: String = "res://assets/art/background/bg_cave_main.png"
const BG_BATTLE_FOREST: String = "res://assets/art/background/bg_battle_forest.png"

# ---------- 人物 ----------
## 打坐姿态：主场景左侧长驻的立绘
const PLAYER_MEDITATE: String = "res://assets/art/character/player_meditate_ink.png"
## 持剑姿态：战斗界面用
const PLAYER_FIGHT: String = "res://assets/art/character/player_fight_ink.png"
const MONSTER_SNAKE: String = "res://assets/art/monster/snake_demon_ink.png"

# ---------- 界面部件 ----------
const BTN_SCROLL_NORMAL: String = "res://assets/art/ui/btn_scroll_normal.png"
const BTN_SCROLL_ACTIVE: String = "res://assets/art/ui/btn_scroll_active.png"
const PANEL_SCROLL: String = "res://assets/art/ui/panel_scroll.png"
const BTN_SEAL: String = "res://assets/art/ui/btn_seal.png"

# ---------- 图标 ----------
const IC_CULTIVATION: String = "res://assets/art/icon/ic_cultivation.png"
const IC_CRYSTAL: String = "res://assets/art/icon/ic_crystal.png"
const IC_TOKEN: String = "res://assets/art/icon/ic_token.png"
const IC_ENERGY: String = "res://assets/art/icon/ic_energy.png"

# ---------- 字体 ----------
const FONT_MAIN: String = "res://assets/fonts/LXGWWenKaiLite-Regular.ttf"
