# Repository Guidelines

## Project Structure

This repository manages dotfiles for Linux, Windows, and Termux with chezmoi.
`.chezmoiroot` points to `home/`, which mirrors the destination home directory.
**Generally**, Linux application settings live under `home/dot_config/`,
and Windows settings live under `home/AppData/` and `home/Documents/`.
Shared templates live in `home/.chezmoitemplates/`,
package lists in `home/.chezmoidata/packages.yaml`,
and setup hooks in `home/.chezmoiscripts/`.
See `docs/` for platform notes, `assets/` for repository screenshots,
and `home/Pictures/` for managed visual assets.

## Development and Testing

- `chezmoi diff` previews changes against your home directory when this checkout is your configured source.
- `chezmoi apply --dry-run --verbose` previews the operations chezmoi would perform.
- `chezmoi apply` installs the managed files and runs applicable hooks.
  Review the preview before applying changes to your home directory.
- `docker build -t dotfiles-debian .` builds the full Debian image.
  `docker run -it --rm dotfiles-debian` starts a disposable shell in that image.
  The full build initializes dotfiles from GitHub, so use the local chezmoi preview to validate uncommitted edits.

Verification is manual and platform-specific.
For template or hook changes, check the affected OS branches and smoke-test the application that consumes the generated configuration.
The image workflow smoke-tests the full image with `chezmoi status --no-tty` on `main`.

### Debugging Templates

Run `chezmoi execute-template` from the repository root to inspect rendered output before applying dotfiles.

```sh
chezmoi execute-template --file home/dot_config/glow/glow.yml.tmpl
chezmoi execute-template '{{ .chezmoi.os }}/{{ .chezmoi.arch }}'
chezmoi execute-template --init < home/.chezmoi.yaml.tmpl
```

Use `--file` for source files, a quoted expression to inspect template data,
or stdin to try a snippet without saving it.
Use `--init` for the chezmoi configuration template,
and supply `--promptString name=value` or `--promptBool name=true` when testing a template that calls those prompt functions.
Use `--override-data-file` to try branch-specific data and `--debug` for additional diagnostics.

## Style and Naming

Preserve chezmoi source conventions such as `dot_` for hidden files,
`.tmpl` for templates, and `run_once_` or `run_onchange_` for hooks.
Follow the surrounding file's style.
Use two spaces for files formatted with Prettier or StyLua,
and respect `.prettierrc.json` and `.stylua.toml`.
Use semantic line breaks in Markdown, generally one sentence per line.

## Commits style

Use short, scoped commit subjects such as `vscode: add vim debug keybinding`, or `docs: add bluetooth notes`
Describe the affected platforms and how you verified the change.
Keep plaintext credentials and decrypted keys out of commits.
