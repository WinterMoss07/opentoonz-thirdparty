@echo off
rem Builds Qt 5.15 (qtbase + qtsvg + qtmultimedia + qttools) with the WinTab
rem patch. Expects: the MSVC environment (vcvarsall x64, v142), Strawberry
rem Perl on PATH, jom.exe and the source archives in %SRC%.
rem Usage: build.cmd <version> <install prefix>
setlocal enableextensions
set QTVER=%1
set PREFIX=%2
set ROOT=%CD%
set JOM=%ROOT%\jom\jom.exe

for %%m in (qtbase qtsvg qtmultimedia qttools) do (
  7z x -y "%SRC%\%%m-everywhere-opensource-src-%QTVER%.tar.xz" >nul || exit /b 1
  7z x -y "%%m-everywhere-opensource-src-%QTVER%.tar" >nul || exit /b 1
  del "%%m-everywhere-opensource-src-%QTVER%.tar"
  for /d %%d in (%%m-everywhere-*) do move "%%d" %%m >nul || exit /b 1
)

rem From the repository root: run in a subfolder, git apply silently skips
rem every file of the patch
for %%p in ("%ROOT%\qt\patches\*.patch") do (
  git apply --verbose --directory=qtbase "%%p" || exit /b 1
)
findstr /C:"setWinTabEnabled" qtbase\src\platformheaders\windowsfunctions\qwindowswindowfunctions.h >nul || exit /b 1

pushd qtbase
call configure.bat -prefix "%PREFIX%" -opensource -confirm-license ^
  -release -force-debug-info -ltcg ^
  -platform win32-msvc -opengl desktop -schannel -no-openssl ^
  -no-dbus -no-icu -no-sql-sqlite -no-sql-odbc ^
  -qt-zlib -qt-libpng -qt-libjpeg -qt-pcre -qt-harfbuzz -qt-freetype ^
  -nomake examples -nomake tests || exit /b 1
"%JOM%" || exit /b 1
"%JOM%" install || exit /b 1
popd

for %%m in (qtsvg qtmultimedia qttools) do (
  pushd %%m
  "%PREFIX%\bin\qmake.exe" || exit /b 1
  "%JOM%" || exit /b 1
  "%JOM%" install || exit /b 1
  popd
)
exit /b 0
