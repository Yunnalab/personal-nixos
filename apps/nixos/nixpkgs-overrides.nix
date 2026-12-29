{ nixpkgs-office, ... }:

{
  # 对上游 nixpkgs 包的本地 workaround 集中放在这里，每条都写清原因和上游修复后如何回退。
  nixpkgs.overlays = [
    (final: prev:
      let
        python3 = prev.python3.override {
          packageOverrides = _pyFinal: pyPrev: {
            # pyopenjtalk-plus 0.4.1-post9 用 Cython 3.3.0 编译后，
            # tests/test_frontend.py::test_run_njd_from_mecab_invalid_input_should_not_break_next_call
            # 断言的是 Cython 旧版的报错文案：
            #   测试期望  TypeError("... must be str ...")   ← Cython <= 3.2 没有自动类型检查
            #   实际抛出  TypeError("Expected str, got int")  ← Cython 3.3.0 生成的检查代码
            # 1678 个测试里只有这 1 个失败，是文案不匹配而非功能问题，故只跳过这一条。
            # 上游修好后可以删掉整个模块（它只被 calibre -> piper-tts -> pyopenjtalk-plus 间接引入）。
            pyopenjtalk-plus = pyPrev.pyopenjtalk-plus.overridePythonAttrs (_: {
              disabledTests = [
                "test_run_njd_from_mecab_invalid_input_should_not_break_next_call"
              ];
            });

            # fastmcp 3.4.7（经 mcp-nixos 进入系统闭包）有一个测试快照没跟上 mcp
            # 版本：OAuthClientInformationFull 多序列化出 `issuer: None`，而
            # test_oauth_proxy_storage.py 的 inline snapshot 还按旧字段表比对。
            # 只是快照字段漂移，1 failed / 5787 passed，故只跳过这一条；
            # 上游更新快照后可删掉。
            fastmcp = pyPrev.fastmcp.overridePythonAttrs (old: {
              disabledTests = (old.disabledTests or [ ]) ++ [
                "test_storage_data_structure"
              ];
            });
          };
        };
        # Sphinx 9.2.0 起不再按 srcdir/confdir 解析相对路径的 html_search_scorer，
        # 直接 open() 这个字符串；而 Python 3.14.11 的 Doc/conf.py 写的是
        # "tools/static/search_scorer.js"，nixpkgs 的 sphinxHook 又在项目根目录
        # 跑 sphinx-build，于是报 FileNotFoundError。上游（含 Hydra）都没修，
        # 二进制缓存里没有这个 doc 输出，system-path 只能本地编译 → 构建失败。
        # 修法：patch conf.py 成相对 __file__ 的绝对路径。上游修好后可删。
        python-doc = python3.doc.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace Doc/conf.py \
              --replace-fail 'html_search_scorer = "tools/static/search_scorer.js"' \
                             'html_search_scorer = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tools/static/search_scorer.js")'
          '';
        });
      in
      {
        python3 = python3 // {
          doc = python-doc;
          # withPackages 生成的 env 把 python.passthru.doc 暴露成自己的 doc 输出，
          # 而 system-path 的 buildEnv 正是从那里取 doc 的（只改顶层 doc 不会传导）。
          passthru = python3.passthru // {
            doc = python-doc;
          };
          withPackages = f: (python3.withPackages f) // {
            doc = python-doc;
          };
        };

        # 注意：nixpkgs 里 python3Packages 是独立引用（= python314Packages），
        # 只覆写 python3 不会传导过去，必须显式指回被覆写后的解释器。
        python3Packages = final.python3.pkgs;

        # calibre 9.17.0 的 installCheck 有两处坑：
        #  1) test_speech_dispatcher 假定 speechd 的 python 模块存在，但 nixpkgs 的
        #     speechd-minimal 只装 C 库（上游只在 !speechSupport 时才排除这条）。
        #  2) 新版测试 runner 默认按 CPU 数开子进程并行跑；多个 worker 首次同时解析
        #     共享 fixture simple.epub 时存在写读竞争（build_book 直接写目标路径，
        #     别的 worker 看到文件已存在但尚未写完 → InvalidEpub: OPF file does not
        #     exist at location pointed to by META-INF/container.xml，偶发
        #     test_file_add / test_file_rename ERROR，Hydra 上也因此没缓存）。
        # 处理：强制单进程跑测试（源码里把 num_workers 固定为 1）并排除
        # test_speech_dispatcher。上游修好后再删。
        calibre = prev.calibre.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/calibre/utils/run_tests.py \
              --replace-fail "num_workers = max(1, min(total, os.cpu_count() or 4))" "num_workers = 1"
          '';
          installCheckPhase = prev.lib.replaceStrings
            [ "python setup.py test" ]
            [ "python setup.py test --exclude-test-name test_speech_dispatcher" ]
            old.installCheckPhase;
        });

        # LibreOffice 固定在单独的 nixpkgs-office 输入（flake.nix 里的 a349d4b），
        # 不跟主 nixpkgs 走，避免每次 nixpkgs 升级都从源码重编 LibreOffice
        # （20 核也要几十分钟，而且新版本缓存常常没命中）。产物与当前已安装的
        # libreoffice-qt 一致，升级要手动改 flake.nix 里的 rev。
        libreoffice-qt = nixpkgs-office.legacyPackages.${prev.stdenv.hostPlatform.system}.libreoffice-qt;

        # anki 26.11 的 `pythonDeps` 里只列了 orjson；但本版 nixpkgs 把 orjson 换成了
        # 纯 Python 别名包（orjson-feedstock 的 shim），METADATA 依赖 meteorjson==3.13.0。
        # package.nix 的 uvWheels 没把 meteorjson 的 wheel 链进去，于是 `UV_OFFLINE=1`
        # 下 uv 解析 pylib 依赖时报
        #   No solution found ... because meteorjson was not found in the cache
        # （其实只是本地 wheel 目录缺一个文件）。修法：把 meteorjson 的 dist wheel
        # 补进 UV_FIND_LINKS。上游 pythonDeps 补上 meteorjson 后可删掉这条。
        anki =
          let
            orig = prev.anki;
            wheels = final.runCommand "anki-uv-wheels" { } ''
              mkdir -p $out
              for f in ${orig.env.UV_FIND_LINKS}/*; do
                ln -vsf "$f" $out/
              done
              ln -vsf ${final.python3.pkgs.meteorjson.dist}/*.whl $out/
            '';
          in
          orig.overrideAttrs (old: {
            env = old.env // {
              UV_FIND_LINKS = "${wheels}";
            };
          });
      })
  ];
}
