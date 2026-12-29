{ crychic, pkgs, ... }:

# Crychic：Matrix 客户端（Go + GTK4），2026-12-28 起替代 Sable。
#
# 包来自上游自带的打包 flake（flake.nix 的 `crychic` 输入，源码
# https://github.com/crychic-dev/crychic，固定 v0.1.0；二进制缓存
# crychic.cachix.org 的 substituter/公钥在 modules/nix-settings.nix）。
# 它输出 `crychic`（裁剪了调试信息的构建）和 `crychic-unwrapped`，上游的
# crychic wrapper 已经通过 makeWrapper 补好 GTK4/glycin/gstreamer 等
# dlopen 运行时库和 XDG_DATA_DIRS，所以这里只再套一层补代理环境变量。
#
# 代理：Crychic 的 internal/netproxy 在「系统」代理模式下优先读
# HTTP_PROXY/HTTPS_PROXY/ALL_PROXY/NO_PROXY（见 internal/netproxy/router.go），
# 桌面会话里没有这些环境变量，不设就会走直连/系统代理检测；本机 matrix.org
# 直连不通，所以像 Chrome/Steam 一样固定注入 apps/proxy-data.nix 的 10808
# mixed 端口。要直连就删掉下面四行 --set，或在应用设置里把代理切到「关闭」。
let
  # 端口只在这里定义：apps/proxy-data.nix
  proxy = import ../proxy-data.nix;

  crychic-proxied = pkgs.symlinkJoin {
    name = "crychic";
    paths = [ crychic.packages.${pkgs.stdenv.hostPlatform.system}.crychic ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/crychic"
      makeWrapper "${
        crychic.packages.${pkgs.stdenv.hostPlatform.system}.crychic
      }/bin/crychic" "$out/bin/crychic" \
        --set HTTP_PROXY "${proxy.http}" \
        --set HTTPS_PROXY "${proxy.http}" \
        --set ALL_PROXY "${proxy.socks}" \
        --set NO_PROXY "${proxy.noProxy}"
    '';
  };
in
{
  home.packages = [ crychic-proxied ];
}
