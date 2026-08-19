# BugShot

iPhone 截图，点一下复制到位图剪贴板。到飞书 / Jira / 浏览器直接粘贴。

macOS 14+ · USB 线 · 不是相册备份。

![BugShot](docs/screenshot.png)

[English](#english)

## 开箱即用

```bash
curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
```

装到 `/Applications/BugShot.app` 并打开。接上 iPhone → 解锁 → 点信任 → 屏幕亮着。

没有 release 时，从源码装（需要 Xcode）：

```bash
git clone https://github.com/Luochen-1996/BugShot.git
cd BugShot
./install.sh
```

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

## 从源码构建

```bash
make install    # 编完装到 /Applications
make zip        # 打出 dist/BugShot.zip，给别人用
```

分发包是**未签名**的。`install.sh` 会清掉隔离属性。若你是从浏览器下载 zip：第一次请右键 → 打开。

## 怎么读相册

走 Image Capture（`ICCameraDevice`），不走 Photos.app，不用 AFC 翻 `/DCIM`。

- 扫描只要元数据；点复制或滚到可见才下载到 `~/Library/Caches/BugShot/`
- 缓存 key = `文件夹/文件名 + 时间`
- 相册根：有 `DCIM` 用 DCIM；否则当前层已是 `YYYYMM__` / `NNNAPPLE` / `NNNMSDCF` 就停。从编号/日期最大的相册往回读，截图够用就停

日志：`~/Library/Logs/BugShot/`

## License

MIT

---

## English

Copy iPhone screenshots to the Mac clipboard as a **bitmap** (PNG + TIFF), so Feishu / Jira / the browser paste the image, not a file path.

```bash
curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
```

Plug in the phone, unlock it, tap Trust, keep the screen on. Click **复制最新一张** or press Enter.

Not an album backup. Photos stay on your Mac. MIT licensed.
