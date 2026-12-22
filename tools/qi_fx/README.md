# 松风台晋升序列帧制作工具

[画面规范与六段分镜](../../docs/art/静修晋升特效制作规范.md)　·　[万流归一 v26](../../docs/art/reference/qi_union_v26/万流归一.mp4)　·　[制作卡](制作卡.md)

## 已接入的轻量小境界与水光

0.35.4 的小境界使用[灵气初盈源码](studies/gentle_v29/03_制作记录/craft)独立生成 60 帧。新建空目录，复制该稿的 `03_制作记录` 和 `02_序列帧`，将[基准原画](../../docs/art/reference/qi_union_v26/01_原画)中的 silk.png、heart.png、pulse.png 放入 `01_原画`。用 .NET 9 编译 Q.csproj，在新目录执行 `Q.exe 草稿绝对路径`。水光母版使用[水光原稿和制作方法](studies/README.md)。以下步骤在主工程目录执行，输入分别是这两个母版的根目录。打包会更新对应的运行资源。

```powershell
& $godot --headless --path . --script res://tools/qi_fx/pack.gd -- gentle $gentleDraft
& $godot --headless --path . --script res://tools/qi_fx/pack.gd -- tide $tideDraft
```

使用 Godot 4.6.3 编辑器程序。打包器检查每张源图和裁边范围。水光从 0096 帧起隔帧取样，最后为 0358 帧，保留原图分辨率。导出验证和演出时序见[实机记录](../../docs/art/静修与雷劫-v29.md)。下文是完整的 12 秒审片流程，短版使用上面的独立参数。

## 新建一式

在含有 `project.godot` 的目录运行。建稿和验帧只用 Python 3 标准库。下面以「沧海生月」第 27 稿演示命名，实际制作时换成新名称、英文标识、稿号。

```powershell
python -X utf8 tools/qi_fx/new.py 沧海生月 moon_tide 27
```

默认新建 `../设计稿/松风台-沧海生月序列帧-v27`。可以用 `--root` 选择其他工程外父目录。遇到同名目录立即停止。每稿独立编辑，保留上一个版本。

| 文件 | 用途 |
|---|---|
| 制作卡.md | 写清这一式的轨迹、释放方式、法相、原画来源与验收结果 |
| 01_原画/ | 初始为空。填入 silk.png、heart.png、pulse.png、spirit.png 四张透明原画 |
| 02_序列帧/ | 序列说明 sequence.json 和 back、front 两个输出目录 |
| 03_制作记录/ | 新稿可独立调整的底片、烘焙、合成和编码源码 |
| 逐帧审片.html | 影片、前后层和六段定位。生成影片与序列帧后可直接本地打开 |

## 设计后再烘焙

新稿沿用 v26 的底层时钟。请在**新稿的 03_制作记录 里**调整下表对应部分。仅替换四张图仍会保留原来的六股旋涡和仙人亮点位置。要复现原版，可在独立测试稿中原样放入[基准原画](../../docs/art/reference/qi_union_v26/01_原画)且保留运动代码。

| craft 下的文件 | 修改内容 |
|---|---|
| Make.cs、Air.cs | 光点来向、呼吸、收束曲线、共用颜色与掌心位置 |
| Silk.cs | 路径、翻卷、分股时序、深度分层与随动光点 |
| Core.cs、Bloom.cs | 灵核、气浪和扩散光。冲击原点高度单独设在 Core.cs |
| Ascend.cs | 法相遮罩、出现顺序、轮廓高光和余尘。更换剪影后要移动冠顶和手印的亮点 |
| Plates.cs | PNG 写入与回读、底片遮挡、角色反光、环境调色 |

**先抽帧**　以下 PowerShell 命令适用于 Windows 与 .NET 9 SDK。仅烘焙时无需启动 Godot。`$work` 是每次新建的临时工作区，保留到审片结束。编译或烘焙报错时先修正错误再继续。

```powershell
$project = (Get-Location).Path
$draft = (Resolve-Path -LiteralPath '../设计稿/松风台-沧海生月序列帧-v27').Path
$source = Join-Path $draft '03_制作记录'
$work = Join-Path $env:TEMP ('qi-' + [guid]::NewGuid())
$stage = Join-Path $work 'stage'
dotnet build "$source/craft/Q.csproj" -c Release
$baker = "$source/craft/bin/Release/net9.0-windows/Q.exe"
& $baker $draft $stage bake 30 129 197 246 254 271 305 349
```

**完整出帧**　确认动作和重心后去掉末尾的帧号。重复烘焙会更新本稿的同名 PNG。校验器检查序列清单、两层帧名、尺寸、RGBA 格式、数据块校验和与解压后的扫描行。美术内容、透明边缘和时序连贯性需要回看。

```powershell
& $baker $draft $stage bake
python -X utf8 tools/qi_fx/check.py "$draft"
```

题材导致分镜名称变化时，在本稿的 `sequence.json` 和 `逐帧审片.html` 里同步改名。例如水光爆开后只剩涟漪，末段可命名为「余波」。用 `python -X utf8 tools/qi_fx/check.py "$draft" --viewer-labels` 检查标题一致性。六个定位帧继续沿用 v26。

## 合成审片

1. 在已导入资源的原工程采集松风台夜景。将 `$godot` 设为 Godot 4.6.3 控制台程序的实际路径。采集需要图形环境，使用独立 PowerShell 进程隔离临时目录和用户数据。首次可加 `-Sample` 核对单帧，正式合成需去掉该参数采集全部 360 帧。
2. 保持上面定义的变量，执行下方命令。采集会保存 `stage/plate.rgb` 及 `stage/matte.gray`。合成器读回前后层 PNG，输出 `$work/comp.rgb` 与 `$work/look`。如果传入抽帧编号，只输出静帧。完整采集与合成共需约 2.4 GiB 临时空间，另计 PNG 和成片。
3. 按 [film26.cpp](source/film/film26.cpp) 文件头命令在 VS 2022 x64 Native Tools 编译编码器。将 `$encoder` 指向本稿的 film26.exe。给影片使用新文件名，编码器会拒绝覆盖。影片名要与审片页中的招式名一致。

```powershell
powershell.exe -NoProfile -File "$source/stage/run_stage.ps1" -Project $project -Godot $godot -Output $stage
& $baker $draft $stage preview
& $encoder "$work/comp.rgb" "$draft/沧海生月.mp4" 16000
& $encoder --check "$draft/沧海生月.mp4"
```

需要轻量 GIF 时运行以下命令。输出为 640×400、180 帧、12 秒。

```powershell
dotnet build "$source/gif/Q.csproj" -c Release
& "$source/gif/bin/Release/net9.0-windows/Q.exe" "$work/comp.rgb" "$draft/沧海生月.gif"
```

**最后检查**　用影片判断实际时间和色光，用前后层定位穿帮。完成后把验收结果写进制作卡，清理本次临时目录。工程内只保存确认的基准与必要源文件。

**适用范围**　[sequence.json](sequence.json) 用于记录和验收。帧率、画幅、标记和总帧数还分别写在烘焙器、底片脚本、编码器和审片页里。改版时同步调整各处。换洞府需重取掌心、冲击中心和法相位置，重新检查 [stage.gd](source/stage/stage.gd) 的遮挡取样与旧特效隐藏逻辑。
