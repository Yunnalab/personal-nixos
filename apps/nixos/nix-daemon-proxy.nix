# 让 nix-daemon 的 FOD 构建能走 v2rayN。
#
# 为什么在这里：构建沙箱里的网络请求（`nix-prefetch-git`、cargo vendor 之类的
# FOD）读的是 **nix-daemon 进程自身**的环境变量，不是客户端 shell 的。实测：
# 在终端 `proxy on` 之后跑一个 impureEnvVars = [ "http_proxy" ] 的探针 drv，
# builder 里 `$http_proxy` 仍然是空的；反过来，给 daemon 设上才有值。
# 所以 `proxy on && nh os switch` 对构建**无效**，只能改这里。
#
# 症状（sable 的 cargo 依赖在 GFW 下必挂）：
#   fatal: unable to access 'https://github.com/ruma/ruma/':
#          Connection timed out after 300048 milliseconds
#   → cargo-deps-vendor-staging failed → sable → home-manager-path 全挂
#
# 只设 http(s)_proxy，不设 all_proxy：沙箱里的 git/libcurl 不一定编了 socks
# 支持，`all_proxy=socks5://…` 会直接报 protocol not supported。
# v2rayN 的 mixed 入站同时接受 HTTP 与 SOCKS5，用 HTTP 这种最稳。
{ ... }:

let
  proxy = import ../proxy-data.nix;
in
{
  systemd.services.nix-daemon.environment = {
    http_proxy = proxy.http;
    https_proxy = proxy.http;
    no_proxy = proxy.noProxy;
  };
}
