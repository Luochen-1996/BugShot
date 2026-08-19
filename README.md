# BugShot

iPhone 截图，点一下复制到位图剪贴板。到飞书 / Jira / 浏览器直接粘贴。

macOS 14+ · USB 线 · 不是相册备份。

![BugShot](docs/screenshot.png)

[English](#english)

## 安装（不用 Xcode）

**一行命令：**

```bash
curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
```

装到 `/Applications/BugShot.app` 并打开。接上 iPhone → 解锁 → 点信任 → 屏幕亮着。

也可以打开 [Releases](https://github.com/Luochen-1996/BugShot/releases/latest)，下载 `BugShot.zip` 或 `BugShot.dmg`，把 App 拖进「应用程序」。

若系统提示「已损坏 / 无法打开」：

```bash
xattr -cr /Applications/BugShot.app
open /Applications/BugShot.app
```

这是未签名包的隔离属性，不是坏了。用上面的 `install.sh` 会自动清掉。

## 用法

窗口贴在屏幕右侧、置顶。

| 操作 | 行为 |
|---|---|
| **复制最新一张** | 最新一张原图写入剪贴板（PNG + TIFF） |
| 点缩略图 | 复制这一张原图 |
| `Enter` / 空格 | 复制最新一张 |
| 今天 / 3天 / 全部 | 时间范围 |
| 截图 | 默认开：只看 PNG |
| 自动复制 | 第一次扫描只建基线；之后新 PNG 默认自动复制 |

粘贴必须是原图。缩略图可以糊。

## 三种状态

| 界面 | 含义 |
|---|---|
| 没设备 | 没插线 / 没信任 |
| 已看到 iPhone | 设备在，还没解锁或没允许访问照片 |
| 机名 + 张数 | 相册可读 |

断开后清空列表，下次当第一次扫描。

## 明确不做

不备份整库、不删手机里的图、不把照片传到网上。实拍 HEIC 只有点了那张才会取，并转成位图再写剪贴板。

## 怎么读相册

走 Image Capture（`ICCameraDevice`），不走 Photos.app，不用 AFC 翻 `/DCIM`。

- 扫描只要元数据；点复制或滚到可见才下载到 `~/Library/Caches/BugShot/`
- 缓存 key = `文件夹/文件名 + 时间`
- 相册根：有 `DCIM` 用 DCIM；否则当前层已是 `YYYYMM__` / `NNNAPPLE` / `NNNMSDCF` 就停。从编号/日期最大的相册往回读，截图够用就停

日志：`~/Library/Logs/BugShot/`

## 从源码构建（仅开发）

改代码才需要 Xcode。日常使用下载 Release 即可。

```bash
git clone https://github.com/Luochen-1996/BugShot.git
cd BugShot
make install    # 编完装到 /Applications
make zip        # dist/BugShot.zip
make dmg        # dist/BugShot.dmg，可拖进应用程序
```

## License

MIT

---

## English

Copy iPhone screenshots to the Mac clipboard as a **bitmap** (PNG + TIFF), so Feishu / Jira / the browser paste the image, not a file path.

```bash
curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
```

No Xcode. Plug in the phone, unlock it, tap Trust, keep the screen on.

Or grab `BugShot.zip` / `BugShot.dmg` from [Releases](https://github.com/Luochen-1996/BugShot/releases/latest) and drop the app into Applications.

If macOS says the app is damaged, run `xattr -cr /Applications/BugShot.app` — that clears Gatekeeper quarantine on this unsigned build.

MIT licensed. Xcode is only for building from source.
