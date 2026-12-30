# macOS 和 Linux 版说明

这个 fork 只新增文件，不修改原版 [notscuffed/repkg](https://github.com/notscuffed/repkg) 的任何文件，所以合并原版更新时很少会冲突。

## 新增了什么

| 文件 | 作用 |
| --- | --- |
| `Directory.Build.props`、`packaging/retarget.targets` | 在非 Windows 系统上把 `net472` 换成 `net10.0`。Windows 上的编译方式不变 |
| `packaging/build.sh` | 编译单文件程序并打包，结果在 `Publish` |
| `packaging/test_package.sh`、`packaging/smoke_test.py` | 解开打包好的文件，现场生成一个小 PKG，运行程序并核对解包结果 |
| `packaging/merge_upstream.sh` | 合并原版的 `master`，遇到冲突就停下并还原 |
| `packaging/draft_release.sh`、`packaging/release_notes.md` | 生成 release 草稿和说明文字 |
| `.github/workflows/build.yml` | 每次推送到 `master` 时编译、测试并上传程序 |
| `.github/workflows/release.yml` | 编译、测试，然后准备 release 草稿 |
| `.github/workflows/sync-upstream.yml` | 每周一检查原版更新，也可以手动运行 |

## 下载和运行

| 文件 | 适用 |
| --- | --- |
| `RePKG-macos-arm64.zip` | Apple 芯片的 Mac |
| `RePKG-macos-x64.zip` | Intel 芯片的 Mac |
| `RePKG-linux-x64.tar.gz` | 64 位 x86 Linux，需要 glibc，不支持 Alpine |

程序名是小写的 `repkg`，用法和原版相同，例如 `./repkg extract scene.pkg`。

不需要安装 .NET。.NET 10 官方支持 macOS 15 及更新版本。

macOS 版没有 Apple 开发者签名。如果 macOS 拦截浏览器下载的文件，在解压后的文件夹里运行：

```sh
xattr -d com.apple.quarantine repkg
```

## 发布新版本

1. 在 Actions 里打开 **Release**，点 **Run workflow**。
2. 三个平台都编译成功并通过测试后，会生成一个 release 草稿。任何一个失败都不会有草稿。
3. 在 Releases 页面检查草稿，点 **Publish release**。

公开之前再次运行 **Release**，会用新的草稿替换旧的草稿，在旧草稿里手动改过的文字不会保留。

版本号自动生成，格式是原版版本号加上这里的修订号，例如 `v0.4.0-r1`、`v0.4.0-r2`。

## 同步原版更新

**Sync upstream** 按这个顺序执行：

1. 试着合并原版的 `master`。没有更新就结束。
2. 在三个平台上编译合并后的代码并运行测试。
3. 前两步都成功，才推送到这里的 `master`。新程序在这次运行的页面下载。

有冲突、编译失败或测试失败时，运行会标红，`master` 保持原样。GitHub 会按你的通知设置发邮件。

GitHub 的 macOS 机器不够时，任务会排队，排太久会被取消。这时点 **Re-run failed jobs** 重试。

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
