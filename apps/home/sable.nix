{ sable, pkgs, ... }:

# Sable：Matrix 客户端，用来平替 Element Desktop。
#
# 包来自上游自带的 flake（flake.nix 的 `sable` 输入，源在
# https://git.sable.moe/SableClient/sable-next）。它提供两个包：
#   sable          纯静态 web 构建（config.json 可用 `conf` 参数覆盖）
#   sable-desktop  Electron 45 外壳 + 上面那份 web 构建  ← 这里装的是它
# `sable-desktop` 自己已经 makeWrapper 过（--add-flags app.asar、
# ELECTRON_FORCE_IS_PACKAGED=1、autoUpdate 关掉），所以这里只再套一层补两件事。
#
# 与（2026-12-03 随 Element 一起删掉的）element.nix 的差别，改这个文件前先看：
#   ① **不需要** --password-store=gnome-libsecret。Element 的白屏是 Electron
#      safeStorage 按 XDG_CURRENT_DESKTOP 猜后端导致的；Sable 的加密状态和
#      E2EE 密钥由 matrix-rust-sdk 编译成 WASM（上游 sable-wasm-bindgen-cli）
#      后存在 IndexedDB 里，根本不走 safeStorage。
#   ② 代理必须显式给：Chromium/Electron 的网络栈**不读** http_proxy/
#      all_proxy 环境变量（只有 --proxy-server 才生效），而本机 matrix.org
#      直连不通（症状同 Element：`Invalid /versions response`）。Clash Verge
#      虽然开了 TUN，Element/Chrome 仍然需要这个 flag 才能连上，所以这里照抄。
#      真要直连就把下面两段 --add-flags 删掉。
#   ③ 不做「直连 + 代理」两个面板条目：Sable 同样是 Electron 单实例应用
#      （第二个进程只把旧窗口提到前台就退出，新 flag 不生效），两个条目得配
#      「先停旧实例、等锁释放」的脚本逻辑，收益不值。
let
  # 端口只在这里定义：apps/clash-proxy-data.nix
  clash = import ../clash-proxy-data.nix;

  sable-proxied = pkgs.symlinkJoin {
    name = "sable";
    paths = [ sable.packages.${pkgs.stdenv.hostPlatform.system}.sable-desktop ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/sable"
      makeWrapper "${
        sable.packages.${pkgs.stdenv.hostPlatform.system}.sable-desktop
      }/bin/sable" "$out/bin/sable" \
        --add-flags "--proxy-server=${clash.http}" \
        --add-flags "--proxy-bypass-list=localhost;127.0.0.1;[::1]"
    '';
  };
in
{
  home.packages = [ sable-proxied ];
}
