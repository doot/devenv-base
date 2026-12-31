# devenv-base

Shared development profiles for devenv 2.5 or later.

## Project configuration

Import the base in `devenv.yaml` and keep project-specific settings in `devenv.nix`.

```yaml
require_version: ">=2.5.0"
inputs:
  devenv-base:
    url: github:doot/devenv-base
imports:
  - devenv-base
```

The default profile is `base`. Set `profile` to `python`, `rust`, `golang`, `javascript`, `py-rust` or `all` to enable additional tools.

## Shared dependency pins

`flake.lock` pins nixpkgs, the devenv modules, git-hooks and rust-overlay.
The input name `devenv-base` matters: the project URL replaces `path:.` in the shared YAML, so all four inputs follow the same flake in every project.

To update the shared pins, run `nix flake update` and then `devenv update devenv-base` in this repository. Commit both lockfiles.

In a consuming project, run `devenv update devenv-base` and commit `devenv.lock`.
Projects on the same base revision share those pins. Update project-specific inputs separately with `devenv update <name>`.
