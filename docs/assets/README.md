# 七主题素材来源清单

[逐项清单](inventory.csv) 覆盖 `game/` 中的 307 个导入素材和 1 个藏品着色器。2026-12-23 核对时有 159 个 SVG、121 个 WebP、19 个 OGG、4 个 PNG、4 个 TTF 和 1 个 GDSHADER。未发现 JPEG。扫描包括尚未引用的素材，排除 Godot 缓存、导入映射、普通代码、配置、题库和说明文本。

| 清单状态 | 数量 | 能从本地证据确认的内容 |
| --- | ---: | --- |
| 上游来源待核实 | 11 | 10 张成图及 1 张依赖其中一张的衍生图，详见下表 |
| 有可编辑源稿 | 53 | 可编辑的 SVG 或着色器。需核对作者、创作过程、委托或引入记录 |
| 可定位生成脚本 | 133 | 找到绘图、合成或导出代码。仅下文列出的图做过本次像素复核 |
| 有许可文本 | 111 | 107 个 Lucide 图标和 4 款字体有内嵌声明及对应许可文件 |

状态表示证据类型。未发现记录的条目仍待核实。脚本、提交时间和文件哈希都不能单独证明权利归属或使用范围。

## 优先补证

下列路径相对于 [game/themes/art](../../game/themes/art/)。前 10 张位图与 Git 提交 `297dca8` 中同路径文件的内容一致。仓库中未找到对应的上游绘制工程、生成记录或单独授权材料。

| 主题 | 文件 |
| --- | --- |
| 猫咪午后 | `catnap.webp` |
| 星际漫游 | `cosmos.webp`、`planets.webp`、`stargazer.webp` |
| 口袋掌机 | `arcade_bezel.webp`、`arcade_key.webp`、`arcade_selected.webp`、`arcade_shell.webp`、`arcade_start.webp`、`arcade_switch.webp` |

[season_art.py](../../tools/season_art.py) 直接裁切猫咪底图，导出第 11 张 `seasons/nap.webp`。补证时应同时核对底图和衍生图。按实际取得方式保存原始工程、生成工具及输入记录、委托协议或第三方许可，并与对应文件的哈希关联。

## 图标与字体

[功能图标](../../game/themes/icons/) 保留了 35 个独立 SVG。本次按本地 `build/install_art.py` 中的路径提取和配色规则复核，21 个文件可从下列界面样稿还原为相同的 SVG 文本。这里只记录文件名线索，未收录运行目录的 JS。

- `build/horizon/main.js` 对应 `palette`、`trophy`、`settings`、`clock`、`down`、`back`、`left`、`swap`、`star`、`date`。
- `build/match/play.js` 对应 `pause`、`wand`、`erase`、`grid`、`check`、`undo`、`redo`、`pen`、`bulb`、`lock`、`cross`。
- 另外 14 个未匹配上述样稿，分别为 `badge`、`bookmark`、`brush`、`focus`、`gear`、`hint`、`home`、`list`、`notes`、`paw`、`play`、`saved`、`stats`、`user`。

以上 35 个文件都需确认绘制者或原图标库。另一个目录 `themes/insignia/` 的 107 个 SVG 文件头均声明 `lucide-static v0.468.0` 和 ISC。[该目录的许可](../../game/themes/insignia/LICENSE.txt) 同时提及 Feather（MIT）部分，新版安装包包含 Lucide 和 Feather 各自的许可文本。详见[随包许可和创作证据](../provenance/README.md)。

[字体目录](../../game/themes/fonts/) 中 Outfit、Fredoka、Space Mono、Ma Shan Zheng 的字体名称表与各自 OFL 1.1 文本对应。江南 `calligraphy.webp` 使用了完整的 Ma Shan Zheng Regular 2.003。本次用 [jiangnan.py](../../tools/jiangnan.py) 的 `wordmark` 绘制步骤和本地完整字体复核，852 × 227 的 RGBA 像素全部相同。完整字库的 SHA-256 为 `6d2546bb189c732a8ca29af9e22457b152387d158aa459e4ac2ce1e51788b7fb`。游戏内 `brush.ttf` 子集缺少「漫」「游」，重绘时仍需完整字库。

## 维护与校验

在仓库根目录运行 `python tools/asset_inventory.py --check`。此命令仅依赖 Python 标准库，检查增删、内容变化、重复记录、脚本和许可文件变化。通过只表示清单与当前文件一致。变更来源时，先更新 [分类规则](../../tools/asset_inventory.py)，再运行 `python tools/asset_inventory.py` 生成清单并审阅差异。

`sha256` 为生成清单时素材原始字节的 SHA-256。校验时允许 SVG 和着色器在 LF、CRLF 间转换。`source` 列按顺序列出脚本与主要输入，以 `|` 分隔。`sources_sha256` 依次记录这些文件及 `license_file` 的摘要，跳过素材自身，文本证据统一按 LF 计算。

[字标绘图](../../tools/wordmark.py) 和 [猫咪时段叠层](../../tools/cafe_hours.py) 提取了旧界面样稿的绘制过程。后者仅绘制四帧透明图层。本次在 Pillow 13.0.0 下运行以下两条命令，两个通用字标和猫咪时段叠层的解码像素均一致。更换 Pillow 或 WebP 版本可能改变噪点或编码。将 `--check` 换成 `--out 输出目录` 可在 `game/` 外导出对照图。

```sh
python tools/wordmark.py --check
python tools/cafe_hours.py --check
```
