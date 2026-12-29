{ pkgs, ... }:

# Headlines：Reddit 客户端（GTK4/libadwaita，C++），2026-12-29 加。
#
# 它用 libcurl 直接请求 Reddit / 图片（src/util/HttpClient.cpp 没有设
# CURLOPT_PROXY），libcurl 默认会读 http_proxy / HTTPS_PROXY 等环境变量；
# 桌面会话里没有这些 env，所以像 Chrome/Crychic/Steam 一样用 makeWrapper
# 固定注入 apps/proxy-data.nix 的 10808 mixed 端口（同时写大小写两套，
# libcurl 两套都认、小写优先）。要直连就删掉 wrapper 或这些 --set。
let
  # 端口只在这里定义：apps/proxy-data.nix
  proxy = import ../proxy-data.nix;

  headlines-proxied = pkgs.symlinkJoin {
    name = "headlines";
    paths = [ pkgs.headlines ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/headlines"
      makeWrapper "${pkgs.headlines}/bin/headlines" "$out/bin/headlines" \
        --set http_proxy "${proxy.http}" \
        --set https_proxy "${proxy.http}" \
        --set HTTP_PROXY "${proxy.http}" \
        --set HTTPS_PROXY "${proxy.http}" \
        --set all_proxy "${proxy.socks}" \
        --set ALL_PROXY "${proxy.socks}" \
        --set no_proxy "${proxy.noProxy}" \
        --set NO_PROXY "${proxy.noProxy}"
    '';
  };
in
{
  home.packages = [ headlines-proxied ];
}
