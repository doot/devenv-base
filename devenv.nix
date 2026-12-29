{
  pkgs,
  lib,
  config,
  ...
}: {
  options.shared = {
    languages = {
      rust.enable = lib.mkEnableOption "Rust default options";
      nix.enable = lib.mkEnableOption "Nix default options";
      shell.enable = lib.mkEnableOption "Shell default options";
      python.enable = lib.mkEnableOption "Python default options";
      javascript.enable = lib.mkEnableOption "JavaScript default options";
      golang.enable = lib.mkEnableOption "Golang default options";
    };
  };

  config = {
    name = "Devenv Base Config";

    # Avoid test tasks on shell entry: cachix/devenv@d6b3759 regresses task traversal.
    tasks."devenv:enterTest".after = lib.mkIf (!config.devenv.isTesting) (lib.mkForce []);

    # packages = lib.mkIf config.shared.languages.rust.enable lib.optionals (!config.container.isBuilding && !config.devenv.isTesting) [
    # Development packages to include only when not building a container or testing
    packages = lib.mkIf config.shared.languages.rust.enable [
      pkgs.bacon
      pkgs.lldb
      pkgs.loco # TODO: Make this dependent on something else, or move directly into oic
    ];

    languages = {
      nix = lib.mkIf config.shared.languages.nix.enable {
        # enable = !config.containers.isBuilding;
        enable = true;
        lsp.enable = true;
      };

      shell = lib.mkIf config.shared.languages.shell.enable {
        enable = true;
        lsp.enable = true;
      };

      rust = lib.mkIf config.shared.languages.rust.enable {
        enable = true;
        toolchainFile = ./rust-toolchain.toml;
        lsp.enable = true;
        mold.enable = true;
        rustflags = "-Z threads=8";
      };

      python = lib.mkIf config.shared.languages.python.enable {
        enable = true;
        lsp.enable = true;
        venv = {
          enable = true;
        };
        uv = {
          enable = true;
          sync.enable = true;
        };
      };

      javascript = lib.mkIf config.shared.languages.javascript.enable {
        enable = true;
        lsp.enable = true;
        pnpm = {
          enable = true;
          install.enable = true;
        };
      };

      go = lib.mkIf config.shared.languages.golang.enable {
        enable = true;
        enableHardeningWorkaround = true;
        delve = {
          enable = true;
        };
        lsp = {
          enable = true;
        };
      };
    };

    profiles = {
      base.module = {
        stdenv = pkgs.stdenvNoCC; # Try dropping the C compiler toolchain from the devenv shell (remove if this causes problems).

        shared = {
          languages = {
            nix.enable = true;
            shell.enable = true;
          };
        };

        cachix.pull = ["devenv" "pre-commit-hooks" "nix-community"];

        devcontainer.enable = true;

        delta.enable = true;
        mergiraf.enable = true;

        packages = [
          pkgs.github-cli
          pkgs.hunspellDicts.en_US
          pkgs.nil # TODO: Is this needed? Should be included by git-hooks?
          pkgs.jq # Needed for tasks and CLI script that use jq
          pkgs.yaml-language-server
          pkgs.taplo
          pkgs.stylua
          pkgs.shfmt
          pkgs.shellcheck
          pkgs.neocmakelsp
          pkgs.marksman
          pkgs.lua-language-server
          pkgs.vscode-json-languageserver
          pkgs.hadolint
          pkgs.dockerfile-language-server
          pkgs.docker-compose-language-service
          pkgs.bash-language-server
          pkgs.checkmake
          pkgs.cmake-format
          pkgs.cmake-language-server
          pkgs.autotools-language-server
        ];

        enterShell = ''
          if type angrr >/dev/null 2>&1
          then
            angrr touch --silent --project .
          fi

          echo "Loaded base profile."
        '';

        git-hooks = {
          excludes = [
            "LICENSE"
          ];
          hooks = {
            commitizen.enable = !config.container.isBuilding;
            deadnix.enable = !config.container.isBuilding;
            statix.enable = !config.container.isBuilding;
            alejandra.enable = !config.container.isBuilding;
            markdownlint = {
              enable = !config.container.isBuilding;
              settings.configuration = {
                MD013 = {
                  line_length = 300;
                };
              };
            };
            check-json.enable = !config.container.isBuilding;
            pretty-format-json = {
              enable = !config.container.isBuilding;
              args = ["--no-sort-keys"];
            };
            # check-yaml.enable = !config.container.isBuilding; # TODO: Maybe drop, all it does is load the yaml, which the other two should cover..
            yamllint = {
              enable = !config.container.isBuilding;
              settings.configData = "{extends: relaxed, rules: {line-length: {max: 180}}}";
            };
            yamlfmt.enable = !config.container.isBuilding;
            shellcheck.enable = !config.container.isBuilding;
            actionlint.enable = !config.container.isBuilding;
            check-toml.enable = !config.container.isBuilding;
            lychee = {
              enable = !config.container.isBuilding; # Checks for broken URLs
              settings.flags =
                "--verbose "
                + "--cache=true "
                + "--cache-exclude-status '429, 500..600' "
                + "--exclude-all-private=true "
                + "--exclude='go\/' "
                + "--exclude='https:\/\/(grafana|prom|ntfy|gitea-mirror|changelog)\/' "
                + "--exclude='.*ntfy.*' "
                + "--exclude='.*github\.com\/\\$1' "
                + "--exclude='.*gitlab\.com.*' "
                + "--exclude='.*ticketmaster.com.*' "
                + "--exclude='.*hyprland.org.*' "
                + "--exclude='.*jhauschildt.com.*' "
                + "--exclude='.*.gitlab.io.*' "
                + "--exclude='http:\/\/unix\/' ";
            };
            pre-commit-hook-ensure-sops.enable = !config.container.isBuilding;
            trufflehog.enable = !config.container.isBuilding;
            ripsecrets.enable = !config.container.isBuilding;
            shfmt.enable = !config.container.isBuilding;
          };
        };
      };

      rust = {
        extends = ["base"];
        module = {
          shared.languages.rust.enable = true;

          packages = [
            # pkgs.bacon-ls
            # pkgs.codelldb
            pkgs.bacon
            pkgs.rust-analyzer
            pkgs.lldb
          ];

          enterTest = ''
            rustc --version
            echo "Running tests"
            cargo fmt --check
            cargo build
            cargo clippy --all-targets --all-features
            cargo test
          '';

          enterShell = ''
            echo "Rust version: $(rustc --version)"
            echo "Cargo version: $(cargo --version)"
            echo "RUST_SRC_PATH: $RUST_SRC_PATH"
            echo "Loaded rust profile."
          '';

          git-hooks = {
            hooks = {
              cargo-check.enable = !config.container.isBuilding;
              clippy = {
                enable = true;
                settings.allFeatures = true;
                settings.denyWarnings = true;
              };
              rustfmt = {
                enable = !config.container.isBuilding;
                settings.config-path = ".rustfmt.toml";
              };
            };
          };
        };
      };

      python = {
        extends = ["base"];
        module = {
          shared.languages.python.enable = true;

          packages = [
            pkgs.basedpyright
            pkgs.python314Packages.debugpy
            pkgs.ruff
            pkgs.mypy
          ];

          enterShell = ''
            # Create a symlink to the Python virtual environment for IDE compatibility
            if [ ! -L "$DEVENV_ROOT/venv" ]; then
                ln -s "$DEVENV_STATE/venv/" "$DEVENV_ROOT/venv"
            fi

            echo "Python version: $(python --version)"
            echo "Venv directory: $VIRTUAL_ENV"
            echo "Loaded python profile."
          '';

          git-hooks = {
            hooks = {
              check-python.enable = !config.container.isBuilding;
              ruff.enable = !config.container.isBuilding;
              ruff-format.enable = !config.container.isBuilding;
              uv-check.enable = !config.container.isBuilding;
              mypy.enable = !config.container.isBuilding;
            };
          };
        };
      };

      javascript = {
        extends = ["base"];
        module = {
          shared.languages.javascript.enable = true;

          enterShell = ''
            echo "Loaded JavaScript profile."
          '';

          git-hooks = {
            excludes = [
              "pnpm-lock.yaml"
            ];
          };
        };
      };

      golang = {
        extends = ["base"];
        module = {
          shared.languages.golang.enable = true;

          packages = [
            pkgs.impl
            pkgs.delve
            pkgs.gopls
            pkgs.gotools
            pkgs.gofumpt
          ];

          enterShell = ''
            echo "Loaded Golang profile."
          '';
          treefmt.config.programs.gofmt.enable = true;
          treefmt.config.programs.goimports.enable = true;
          git-hooks = {
            hooks = {
              gotest.enable = !config.container.isBuilding;
              golangci-lint.enable = !config.container.isBuilding;
            };
          };
        };
      };

      py-rust = {
        extends = ["base" "python" "rust"];
      };

      all = {
        extends = ["base" "python" "rust" "javascript" "golang"];
      };
    };
  };
}
