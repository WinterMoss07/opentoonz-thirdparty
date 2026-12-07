# OpenToonz third-party binaries

Prebuilt dependencies for the [WinterMoss07/opentoonz](https://github.com/WinterMoss07/opentoonz)
fork, Windows x64, MSVC v142. The OpenToonz build downloads them from the
releases of this repository instead of compiling them on every run, and
nothing it needs is fetched from a third-party host.

## Layout

- `sources.txt`: every upstream archive, with its SHA-256. The **Mirror
  sources** workflow copies them once into the `sources` release; the build
  workflows only download from there.
- `qt/`: Qt 5.15 build script and patches.
- Build workflows (manual): each publishes a versioned release whose zip is
  pinned, with its SHA-256, by the OpenToonz repository.

## Qt

Qt 5.15 open source, built from the official submodule archives with one
patch (`qt/patches`): the run-time WinTab / Windows Ink switch
(`QWindowsWindowFunctions::setWinTabEnabled`), backported from Qt 6 by
shun-iwasawa for OpenToonz. Qt is LGPL-3.0; the patch and the build script
here are the complete corresponding source of our changes.

The original `Qt5.15.2_wintab.zip` used so far is kept in the `sources`
release as a fallback.
