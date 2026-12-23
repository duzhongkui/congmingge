# 晴格漫游 · 素材来源与名称核对

本次核对日期为 2026 年 12 月 23 日，面向中国大陆安卓发行。工作底稿保留在仓库中。游戏内的「游戏设置 → 关于」提供艺术创作说明和 8 份本地许可文本。

![设置、关于与第三方许可](../stories/credits.jpg)

## 可确认的记录与缺口

- [素材清单](../assets/inventory.csv)逐项记录七个主题及共用资源的相对路径、SHA-256、来源、许可文件、证据类别和后续核对事项。清单共 310 项，含 309 个媒体文件和 1 个着色器。
- 《枕水轻吟》的[乐谱、三段无词吟唱和合成代码](../../tools/compose_whisper.py)均在项目内。伴奏、主旋律及合成女声在编码前合成一条立体声 Ogg。复用项目原有琵琶音色生成函数，无外部乐谱、录音、克隆音色或音源库输入。
- **11 项旧图仍需补充上游记录。** 猫咪午后的底图及衍生图、星际漫游的三张图、口袋掌机的六张图可以追到仓库中的成图。现有记录不足以独立核实其创作或引入过程和商用权利。[逐项说明](../assets/README.md)中列有文件名和提交线索。保留原界面，尚未替换这些图。
- 35 个功能图标保留了 SVG 源文件，其中 21 个与本地旧样稿路径一致。它们与 107 个带 Lucide 标识的勋章图标分开登记。源码、可重绘结果和文件哈希可以帮助核对版本，不能单独证明权属。发布前应结合实际创作或引入记录确认使用范围。
- 江南的画名采用「画桥灯市」「樱落长堤」「荷风入梦」「湖上晚霞」「枫染秋山」「银杏流金」。中英文显示、日历、赏景和收藏共用[同一张表](../../game/themes/jiangnan.gd)。原月序、成就、存档键和等级不变。商店图片与宣传可使用[新版首页](../stories/jiangnan.jpg)，避免把场景写成实景复刻、官方指定或合作项目。

## 随包许可

| 内容 | 本地许可 | 核对依据 |
| --- | --- | --- |
| Godot 4.8 stable | [引擎 MIT](../../game/licenses/Godot.txt) 和 [依赖声明](../../game/licenses/Godot-thirdparty.txt) | [引擎说明](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html)、[对应版本 LICENSE](https://github.com/godotengine/godot/blob/4.8-stable/LICENSE.txt) 与 [COPYRIGHT](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt) |
| Lucide 与 Feather | [ISC](../../game/themes/insignia/LICENSE.txt) 与 [MIT](../../game/licenses/Feather.txt) | [Lucide 0.468.0](https://github.com/lucide-icons/lucide/blob/0.468.0/LICENSE) 和 [Feather](https://github.com/feathericons/feather/blob/main/LICENSE) |
| 四款字体 | [Outfit](../../game/themes/fonts/outfit-OFL.txt)、[Fredoka](../../game/themes/fonts/fredoka-OFL.txt)、[Space Mono](../../game/themes/fonts/spacemono-OFL.txt)、[Ma Shan Zheng](../../game/themes/fonts/mashanzheng-OFL.txt) | [SIL Open Font License 1.1](https://openfontlicense.org/open-font-license-official-text/) |

Outfit 为 500 字重静态实例。Ma Shan Zheng 用于江南字标与印章，随包的 `brush.ttf` 是 25 个汉字的子集，重绘字标所需的完整字库版本及摘要见[字体记录](../assets/README.md)。界面调用的设备中文系统字体由操作系统提供。

## 名称初筛

公开检索覆盖游戏主名称、英文名和七个主题的中英文名称。主名称「晴格漫游」「SumSkies」本次未找到可核实的同名游戏条目。曾用默认名「聪明格」有[同名游戏页面](https://www.9game.cn/congmingge/diannaoban)。安卓包默认显示名已与中文名统一，英文仍为 SumSkies。保留原包名 `com.congmingge.puzzle` 与本地工程存档目录。

以下记录只说明找到相关公开用例。不同地区的应用商店、活动、角色名和标题的一部分，都不能直接确定中国大陆的商标权利状态。现有主题名保留在游戏内用于区分皮肤。

| 游戏内名称 | 检索线索 |
| --- | --- |
| 猫咪午后 / Catnap | 有同前缀的 [Catnap: Cozy Cat Puzzle](https://play.google.com/store/apps/details?id=com.edigames.sunpatch) 和 [CatNap 角色](https://poppyplaytime.com/pages/catnap) |
| 星际漫游 / Star Voyage | [同名主题活动](https://www.taptap.cn/game-event/9440) 和 [英文同名游戏](https://play.google.com/store/apps/details?id=com.miramastudio.StarVoyage) |
| 口袋掌机 / Pocket Arcade | [英文同名游戏](https://play.google.com/store/apps/details?id=com.fatman.games.pocket.arcade) |
| 深海奇旅 / Reef Voyage | [同名皮肤系列](https://www.taptap.cn/moment/542079066421856220) |
| 烟雨江南 / Misty Waters | [同名主题版本](https://game.xiaomi.com/viewpoint/1674475490_1777305600267_16) 和 [同前缀英文游戏](https://play.google.com/store/apps/details?id=com.magicboxstudio.mistywaters) |
| 塞北长歌 / Prairie Song | 找到词序相近的 [Song Of The Prairie](https://store.steampowered.com/app/1350840/Song_Of_The_Prairie/)，本次未核实完全相同的游戏名 |
| 魔法学院 / Magic Academy | [中文同名条目](https://www.taptap.cn/app/216188) 和 [英文同名条目](https://apps.apple.com/cn/app/magic-academy/id1659362125) |

**商标核验尚未完成。** 可访问[国家知识产权局商标查询说明页](https://sbj.cnipa.gov.cn/trademark-query)，本次进入交互查询服务时返回 HTTP 403，未取得逐项在先申请、近似商标、核定商品或服务及有效状态。正式发行前建议重点核对游戏主名称及拟在商店推广的名称，包括文字、近似读音和图形标识。可下载游戏软件对应 [WIPO 第 9 类 090829](https://nclpub.wipo.int/enfr/pdf-download.pdf?classNumber=9&dateInForce=20260101&lang=en&tab=&viewMode=flat)，若提供在线游戏服务，再核对[第 41 类 410094](https://nclpub.wipo.int/enfr/pdf-download.pdf?classNumber=41&dateInForce=20260101&lang=en&tab=&viewMode=flat)。本记录仅用于初筛。

## 离线归档与复核

- 在项目根目录运行 `python tools/asset_inventory.py --check` 检查文件与证据索引。清单差异应先核对来源再更新。完整回归和 UI 测试会检查清单。
- 运行 `python tools/archive_art.py` 在本机 `build/` 下生成按内容命名的归档，收录表内文件、绘图和配乐源码、许可文本、说明与设计截图。包内 `manifest.json` 包含工作区基准提交和每个文件的 SHA-256，脚本会重新读取压缩包逐项比对。用于内部存档，含仍需核对的素材，未上传外部平台。
- `godot.cmd verify` 核对离线阅读、暂停返回、七主题界面、屏幕边缘、画作比例和小龟运动。原有题库规则和输入未变时复用验证记录。
- `godot.cmd build` 会检查 8 份许可原文是否完整写入安卓包，并核验签名。应用内的说明和许可页不替代素材权利核验。
