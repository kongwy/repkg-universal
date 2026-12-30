# macOS 版说明

这个 fork 只新增文件，不修改原版 [notscuffed/repkg](https://github.com/notscuffed/repkg) 的任何文件，所以合并原版更新时很少会冲突。

## 新增了什么

| 文件 | 作用 |
| --- | --- |
| `Directory.Build.props`、`macos/retarget.targets` | 在非 Windows 系统上把 `net472` 换成 `net10.0`。Windows 上的编译方式不变 |
| `macos/build.sh` | 编译 Apple 芯片用的单文件程序，结果在 `Publish/macos` |
| `macos/smoke_test.py` | 现场生成一个小 PKG，运行程序并核对解包结果 |
| `macos/merge_upstream.sh` | 合并原版的 `master`，遇到冲突就停下并还原 |
| `.github/workflows/macos.yml` | 每次推送到 `master` 时编译、测试并上传程序 |
| `.github/workflows/sync-upstream.yml` | 每周一检查原版更新，也可以手动运行 |

## 下载和运行

1. 打开 Actions 里最近一次成功的 **macOS build**，下载 `RePKG-macos-arm64.tar.gz`。文件保留 90 天，过期后点 **Run workflow** 重新编译。
2. 解压后运行。不需要安装 .NET，需要 Apple 芯片和 macOS 14 或更新版本。

程序没有 Apple 开发者签名。如果 macOS 拦截浏览器下载的文件，先运行：

```sh
xattr -d com.apple.quarantine RePKG
```

## 同步原版更新

**Sync upstream** 按这个顺序执行：

1. 试着合并原版的 `master`。没有更新就结束。
2. 在 macOS 上编译合并后的代码并运行测试。
3. 前两步都成功，才推送到这里的 `master`。新程序在这次运行的页面下载。

有冲突、编译失败或测试失败时，运行会标红，`master` 保持原样。GitHub 会按你的通知设置发邮件。

公开仓库连续 60 天没有活动时，GitHub 会停用定时运行。到时在 Actions 页面重新启用，或者直接手动运行。

### 手动解决冲突

```sh
git fetch https://github.com/notscuffed/repkg.git master
git merge FETCH_HEAD
# 改好冲突的文件，再执行：
git add -A
git commit
git push
```

如果原版自己新增或修改了 `.github/workflows` 里的文件，自动推送会被 GitHub 拒绝，也要用上面的方法合并一次。
