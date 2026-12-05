{ pkgs, ... }:

let
  # Kazumi 内置的 libmpv 在 mpv_create() 里强制要求 LC_NUMERIC 是 C/POSIX：
  #   struct MPContext *mp_create(void) {
  #     if (!check_locale()) { fprintf(stderr, "Non-C locale detected..."); return NULL; }
  # 系统默认 LANG=zh_CN.UTF-8，GTK 启动时 setlocale(LC_ALL, "") 会把 LC_NUMERIC
  # 变成 zh_CN.UTF-8，于是 mpv_create() 返回 NULL，Kazumi 报
  #   PlayerController: failed to initialize video | Bad state: mpv_create failed
  # 表现就是「所有番剧源都解析失败 / 一直转圈」（跟代理、源无关）。
  # 这里在 wrapper 里把 LC_NUMERIC 钉成 C（不动 LC_ALL/LANG，界面仍是中文）。
  #
  # 第二个问题（2026-12-05）：界面全黑、窗口在但一帧都不画。
  # media_kit 的 Dart 侧用 dlopen("libmedia_kit_event_loop.so") + dlopen("libmpv.so.2")
  # 这种**裸文件名**加载，只认 LD_LIBRARY_PATH，不认可执行文件自身的 RUNPATH。
  # nixpkgs 的 kazumi 本来在 preFixup 里往 gappsWrapperArgs 塞了
  #   --prefix LD_LIBRARY_PATH : "${mpv-unwrapped}/lib:$out/app/kazumi/lib"
  # 但 flutter.buildFlutterApplication 自己也会定义 preFixup，把包里的这份整个覆盖掉
  # （实测 drv 的 preFixup 只剩 extraWrapProgramArgs=...），于是这条 LD_LIBRARY_PATH 丢失。
  # 症状：stderr 报 Unhandled Exception: Couldn't resolve native function
  # 'media_kit_prepare_libmpv' ... Failed to load dynamic library 'libmedia_kit_event_loop.so'，
  # Dart UI isolate 挂掉 → 全黑窗口（和代理、locale、驱动都无关）。
  # 这里把两个目录补回 LD_LIBRARY_PATH：包内插件目录 + 系统 mpv-unwrapped 的 libmpv。
  kazumi-c-locale = pkgs.symlinkJoin {
    name = "kazumi";
    paths = [ pkgs.kazumi ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/kazumi \
        --set LC_NUMERIC C \
        --prefix LD_LIBRARY_PATH : "${pkgs.kazumi}/app/kazumi/lib:${pkgs.mpv-unwrapped}/lib"
    '';
  };
in
{
  # 替换原 kazumi（packages.nix 中不再重复列出，避免 bin 冲突）
  environment.systemPackages = [ kazumi-c-locale ];
}
