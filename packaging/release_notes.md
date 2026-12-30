Unofficial macOS and Linux builds of [notscuffed/repkg](https://github.com/notscuffed/repkg) @VERSION@, built from upstream commit notscuffed/repkg@@UPSTREAM@. This fork changes only how RePKG is built. It is not affiliated with the original author.

| File | For |
| --- | --- |
| `RePKG-macos-arm64.zip` | Macs with Apple silicon |
| `RePKG-macos-x64.zip` | Macs with an Intel processor |
| `RePKG-linux-x64.tar.gz` | 64-bit x86 Linux with glibc, such as Ubuntu, Debian or Fedora (not Alpine) |

You do not need to install .NET. The macOS builds are meant for macOS 15 or newer.

The macOS builds are not signed with an Apple developer certificate. If macOS blocks RePKG after a browser download, run this in the unpacked folder:

```sh
xattr -d com.apple.quarantine repkg
```

**Tested:** GitHub Actions ran each build on its own platform, listing and extracting a small generated package and converting RGBA8888, DXT1, DXT5, animated and video textures.

**Known upstream behaviour:** animated textures are saved as GIF data in a file with a `.png` extension. Rename it to `.gif` if your viewer refuses it.

**Not tested:** packages from real wallpapers, other texture formats, and Linux distributions other than Ubuntu and Debian.

RePKG is under the MIT License. Each download contains the licences of RePKG, its libraries and the .NET runtime.
