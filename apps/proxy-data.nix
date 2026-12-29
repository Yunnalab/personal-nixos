# v2rayN 本地混合端口（HTTP 与 SOCKS5 共用，Xray/sing-box 的 mixed 入站）的纯数据，
# 不是模块。
#
# 谁在用（改端口时只需要改这里，然后 rebuild）：
#   apps/nixos/steam.nix                  Steam 客户端的 *_proxy
#   apps/nixos/docker.nix                 Docker daemon 的 proxies
#   apps/nixos/nix-daemon-proxy.nix       nix-daemon 的 http(s)_proxy
#   apps/home/chrome.nix                  Chrome 的 --proxy-server
#   apps/home/crychic.nix                 Crychic 的 HTTP(S)_PROXY 环境变量
#   apps/home/headlines.nix               Headlines 的 HTTP(S)_PROXY 环境变量
#   home/cloudygirl/shell.nix             Fish 的 proxy 函数
#
# 放在 apps/ 根目录而不是 apps/nixos/：NixOS 侧和 Home Manager 侧都用它。
#
# 端口本身在 v2rayN 面板「设置 → 参数设置 → v2rayN 设置 → 本地监听端口」里配，
# 默认 10808，v2rayN 8.x 起这个端口是 mixed 入站（HTTP 与 SOCKS5 共用），
# 这里必须与面板里的值一致，否则上面这几个消费方会连不上。
# 注意：v2rayN 把配置和内核放在 ~/.local/share/v2rayN（GUI 管理），端口不在这里声明。
let
  host = "127.0.0.1";
  port = 10808;
in
{
  inherit host port;
  http = "http://${host}:${toString port}";
  socks = "socks5://${host}:${toString port}";
  # 本机回环不走代理（Docker daemon 等）
  noProxy = "localhost,127.0.0.1,::1";
}
