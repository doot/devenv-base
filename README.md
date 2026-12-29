# devenv-base

Shared development profiles for devenv 2.5 or later.

## Project configuration

Import the base in `devenv.yaml` and keep project-specific settings in `devenv.nix`.

```yaml
require_version: ">=2.5.0"
inputs:
  devenv-base:
    url: github:doot/devenv-base
    flake: false
imports:
  - devenv-base
```

The default profile is `base`. Set `profile` to `python`, `rust`, `golang`, `javascript`, `py-rust` or `all` to enable additional tools.

## Dependency updates

Each project pins the base and its dependencies in its own `devenv.lock`.
Run `devenv update devenv-base` to pick up shared configuration changes, or `devenv update` to update all inputs.
