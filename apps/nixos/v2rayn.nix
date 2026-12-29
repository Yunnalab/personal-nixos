{ pkgs, lib, ... }:

{
  # v2rayN — 图形代理客户端（Avalonia 界面 + Xray/sing-box 内核）
  # 2026-12-17 nixpkgs 把 clash-verge-rev 当作无人维护包删掉了
  # （连同 programs.clash-verge 模块一起），这里改用同在 nixpkgs 的 v2rayn。
  environment.systemPackages = [ pkgs.v2rayn ];

  # TUN 模式（Linux 下 v2rayN 通过 sudo 跑核心、自带 xray_tun / singbox_tun 入站）
  # 需要 loose 的反向路径过滤，否则内核丢包。原来由 programs.clash-verge.tunMode
  # 模块 mkDefault 成 "loose"，模块没了要在这里补上。
  networking.firewall.checkReversePath = lib.mkDefault "loose";

  # 说明：v2rayN 的订阅、内核（~/.local/share/v2rayN/bin，GUI 里「检查更新」下载）、
  # 端口和 TUN 开关都由 GUI 管理，不在这里声明式配置。
  # Linux 下 TUN 需要先在 v2rayN 设置里填 sudo 密码（它用 `sudo -S` 启动核心）。

  # 清理旧 Clash Verge 的残留：serviceMode 留下的 root 所有权文件普通用户删不掉
  # （例如 ruleset/ 目录），用 activation（以 root 运行）一次性清掉整个数据目录。
  system.activationScripts.clash-verge-cleanup = ''
    rm -rf /home/cloudygirl/.local/share/io.github.clash-verge-rev.clash-verge-rev
    rm -rf /home/cloudygirl/.config/io.github.clash-verge-rev.clash-verge-rev
    rm -rf /run/user/1002/clash-verge-rev
  '';
}
