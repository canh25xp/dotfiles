# Dotfiles review

Start with the WSL modifier and the image release workflows.
The WSL modifier can erase an existing configuration,
and a tagged release can export filesystems from an unrelated build.

## Fix first

### 1. Preserve existing WSL settings

On the simulated Windows 21H2 branch, the modifier returned an empty file.
On 22H2 it changed `networkingMode=nat` to `networkingMode=mirrored`,
but it also changed a comment containing `destination` to `destimirroredion`.
Return the input unchanged on unsupported hosts and update only the `networkingMode` key in the `[wsl2]` section on supported hosts.
Use the Windows build or another reliable capability check in place of a lexical comparison of display labels.
[WSL modifier](home/modify_dot_wslconfig#L2) · [Microsoft WSL documentation](https://learn.microsoft.com/windows/wsl/networking#mirrored-mode-networking)

### 2. Build the dotfiles from the checked-out revision

`DOTFILES_SHA` changes the log and cache key, while `chezmoi init canh25xp --depth 1` still clones the upstream default branch.
A pull request or an older release tag can therefore build the package list from its own revision and apply dotfiles from another.
Copy the checkout's `home/` into the build and initialize chezmoi from that source.
The local build instructions can then promise that uncommitted dotfile changes are included.
[Dockerfile](Dockerfile#L92) · [Build workflow](.github/workflows/build-and-push.yml#L58) · [Docker build context](https://docs.docker.com/build/concepts/context/)

### 3. Make release archives depend on the matching image build

The release workflow starts independently on tag pushes and pulls `latest` and `minimal`.
The build workflow publishes separate semver tags for tag builds, so those floating tags can point at a different commit even after the tag build succeeds.
Make export depend on the successful tagged build and pull both images by their build digests.
Create the export containers with `docker create` so their default commands never run during packaging.
[Export workflow](.github/workflows/export-and-release.yml#L3) · [Image tags](.github/workflows/build-and-push.yml#L49)

### 4. Treat missing Scoop config as an empty JSON object

A clean temporary apply failed with `fromJson: EOF` because the modifier parses empty input as JSON.
Default blank input to `{}`, keep failing on malformed nonempty JSON, and preserve existing keys when applying the managed values.
Verify with missing, empty, and populated destination files.
[Scoop modifier](home/dot_config/scoop/modify_config.json#L3)

### 5. Move age key setup ahead of target rendering

Chezmoi computes target state before running `run_before_` hooks.
The existing key hooks can therefore run too late for templates that need the key,
and the Bash hook reports success after three failed attempts or a noninteractive skip.
Put key setup in an explicit bootstrap command that uses chezmoi's configured paths.
Run it before enabling secrets and applying dotfiles,
and have both platform implementations report failures consistently.
[Bash key hook](home/.chezmoiscripts/run_once_before_00-decrypt-private-key.sh.tmpl#L22) · [PowerShell key hook](home/.chezmoiscripts/run_once_before_00-decrypt-private-key.ps1#L17) · [Chezmoi application order](https://www.chezmoi.io/reference/application-order/) · [Chezmoi script state](https://www.chezmoi.io/reference/target-types/)

### 6. Limit the Git ownership exception to the affected checkout

The dubious-ownership workaround globally trusts every repository with `safe.directory '*'`.
For a checkout you own, correct its ownership.
For an intentionally shared and trusted checkout, document adding its specific absolute path.
[Git troubleshooting](docs/misc.md#L63) · [Git configuration reference](https://git-scm.com/docs/git-config#Documentation/git-config.txt-safedirectory)

### 7. Replace Git's plaintext credential fallback

The default `credential.helper = store` can persist credentials to disk in plaintext for remotes without a matching override.
Use the platform's credential store where available, or let Git prompt when no helper is configured.
Document how to migrate any existing entries without displaying their contents.
[Git credential config](home/dot_config/git/config.tmpl#L12) · [Git credential-store manual](https://git-scm.com/docs/git-credential-store)

### 8. Pass Ollama settings into the container

Quadlet's dry run showed that `OLLAMA_CONTEXT_LENGTH` and `OLLAMA_HOST` are exported to the host service,
while the generated `podman run` command has no corresponding environment options.
Move both settings under `[Container]` and verify the generated command contains them.
The same command requires an NVIDIA CDI device despite the comment calling it optional.
Move the device request into a GPU-specific drop-in so the base unit can run on CPU-only hosts.
[Ollama Quadlet](home/dot_config/containers/systemd/ollama.container#L15) · [Podman Quadlet reference](https://docs.podman.io/en/latest/markdown/podman-systemd.unit.5.html#environment)

### 9. Give Gitea and nginx distinct host ports

Both units publish host port 3000, so the second one to start cannot bind it.
The nginx unit also mounts an `nginx.conf` that the repo does not supply.
Add the proxy config and use a shared Podman network with Gitea reachable by its container name.
Publish the frontend port on nginx and give Gitea a separate host mapping only if direct access is needed.
[Gitea Quadlet](home/dot_config/containers/systemd/gitea.container#L8) · [nginx Quadlet](home/dot_config/containers/systemd/nginx.container#L10)

## Functional bugs and platform consistency

### 10. Quote the tealdeer custom pages path for TOML

Rendering with a simulated Windows home such as `C:\Users\Test` produced invalid TOML.
Build the path with `joinPath` and quote the complete value with `quote`.
Parse the rendered TOML for both Windows and Linux and check that the decoded path points to the installed page directory.
[tealdeer template](home/dot_config/tealdeer/config.toml.tmpl#L39)

### 11. Migrate the Windows Alacritty config and fix its WSL arguments

The Windows config uses the deprecated top-level `import` and `[shell]` keys that Linux already migrated.
It also passes the entire WSL command line as one argument.
Use `[general]` and `[terminal.shell]`, pass `["-d", "<distro>", "--cd", "~"]`, and share the distro name with Windows Terminal or make it a per-machine setting.
[Windows Alacritty](home/AppData/Roaming/alacritty/alacritty.toml#L1) · [Windows Terminal](home/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState/settings.json.tmpl#L118) · [Alacritty 0.14 changelog](https://github.com/alacritty/alacritty/blob/master/CHANGELOG.md#0140)

### 12. Match the Alacritty font to the provisioned font

Chezmoi downloads Cascadia Mono, but both Alacritty configs request CaskaydiaCove, which is the patched Cascadia Code family.
Set both configs to CaskaydiaMono, as Windows Terminal and the editor configs already do.
If both variants are intentional, add Cascadia Code to the relevant provisioning steps.
[Font external](home/.chezmoiexternal.yaml.tmpl#L36) · [Linux Alacritty](home/dot_config/alacritty/alacritty.toml#L17) · [Windows Alacritty](home/AppData/Roaming/alacritty/alacritty.toml#L14) · [Nerd Fonts family list](https://github.com/ryanoasis/nerd-fonts#patched-fonts)

### 13. Use the actual hover focus context key

The `k` binding for scrolling up in an editor hover uses `editorHoveredFocused` in all three editor configs.
Change it to `editorHoverFocused`, matching the other three directions and the VS Code source,
and test all four keys with the hover focused.
[Linux VS Code](home/dot_config/Code/User/keybindings.json#L13) · [Windows VS Code](home/AppData/Roaming/Code/User/keybindings.json#L18) · [Antigravity](home/dot_config/Antigravity/User/keybindings.json#L13) · [VS Code context keys](https://github.com/microsoft/vscode/blob/main/src/vs/editor/common/editorContextKeys.ts)

### 14. Parse ADB device choices as decimal and share the selection logic

With ten stub devices, typing `010` selected device 8 and typing `08` raised a Bash arithmetic error.
Both wrappers validate digit strings and later use Bash arithmetic.
Use one selector for both commands, convert a validated choice to base 10, then range-check it and stop if ADB itself fails.
Keep `ANDROID_SERIAL` as the explicit override.
[adbw](home/dot_local/bin/executable_adbw#L28) · [adb-shell](home/dot_local/bin/executable_adb-shell#L39)

### 15. Retry the end-of-day popup after a display failure

In a stubbed run, `tmux display-popup` failed and the script still left the marker,
so the next invocation skipped the popup.
Check that a tmux client is available and persist the marker only after a successful popup.
If concurrent tmux status refreshes can invoke the script, use an atomic lock while the popup command runs.
[letmeout](home/dot_local/bin/executable_letmeout#L90)

### 16. Make synchronization follow the provisioned repository set

`synchronize` requires every hardcoded path to exist before it works.
A default bootstrap installs `.config/nvim`, while the script requires `.config/nvim-lazy` and private repositories that are provisioned only for selected profiles.
Render the repository list from shared chezmoi data, honor the configured source directory, and retain the clean-tree check for the repositories selected for the current machine.
[Synchronization script](home/dot_local/bin/executable_synchronize#L8) · [Externals](home/.chezmoiexternal.yaml.tmpl#L1)

### 17. Resolve the filename at each Git revision

`file-prev` and `file-next` enumerate commits with `git log --follow`, then always look up the current pathname.
In a temporary repo that renamed `old.txt` to `new.txt`, Git found the original commit and the lookup at that commit failed.
Move the shared navigation code into one helper and track the historical pathname at each rename.
Test traversal in both directions across a rename.
[Git file-history aliases](home/dot_config/git/config.tmpl#L129)

### 18. Use provisioned or explicitly configured SSH signing keys

The personal signing key is set to `id_ed25519_github.pub` in two places, but the managed personal public key has a different name.
On a clean machine, even the default signing key path may be absent.
Resolve the signing key from one profile setting, and only configure it when that key is provisioned or the machine has explicitly supplied a path.
[Main Git config](home/dot_config/git/config.tmpl#L1) · [Personal Git config](home/dot_config/git/config-personal.tmpl#L1) · [Managed personal public-key template](home/dot_ssh/id_ed25519_home_pc.pub.tmpl)

### 19. Give the two lf commands distinct bindings

The Linux config maps `gs` to Git status, then maps `gs` again to fuzzy text search.
Keep `gs` for status alongside the other Git mappings and assign search a different free key.
[Linux lf config](home/dot_config/lf/lfrc#L97)

### 20. Resolve Kanata's executable with a valid systemd path

Systemd leaves `$HOME` literal inside `Environment=`, so service startup cannot find Kanata installed only in Cargo's bin directory.
Use `%h/.cargo/bin` for the PATH entry or configure the executable's absolute path.
Quote the config path and verify startup with a Cargo-only install.
[Kanata service](home/dot_config/systemd/user/kanata.service#L5) · [systemd.exec](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec#Environment=)

### 21. Report WinGet failures to chezmoi

The install hook invokes WinGet without explicitly propagating its native exit status.
Under the configured file-based PowerShell invocation, an unsuccessful WinGet run can leave the script reporting success.
Exit with `$LASTEXITCODE` after WinGet and verify with a failing stub.
Keep the multiple-ID invocation for WinGet versions that support it.
[WinGet hook](home/.chezmoiscripts/run_onchange_before_00-install-packages.ps1.tmpl#L28) · [PowerShell command-line parameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_pwsh#-file---f) · [WinGet install documentation](https://learn.microsoft.com/windows/package-manager/winget/install#install-multiple-packages)

### 22. Define the proxy command where it can run

`proxy_on` is defined for all interactive Bash sessions, while `_proxy_init` is created only in work login shells.
Elsewhere, the command can fail and still print an activation message.
Place both in the same work-only interactive startup block, keep the initial network probe in the login path if needed,
and report success only when a proxy is selected.
[Bash aliases](home/dot_bash_aliases.tmpl#L116) · [Bash login profile](home/dot_bash_profile.tmpl#L76)

## Deprecated configuration and repeated code

### 23. Use the supported grep options in Bash aliases

The aliases call the deprecated GNU grep entry points `fgrep` and `egrep`,
which emit obsolescence warnings in newer releases.
Keep the shortcuts if they are useful and implement them with `grep -F --color=auto` and `grep -E --color=auto` respectively.
[Bash aliases](home/dot_bash_aliases.tmpl#L107) · [GNU grep manual](https://www.gnu.org/software/grep/manual/grep.html)

### 24. Move fetch customizations to Fastfetch

Package setup already installs Fastfetch,
while the repository keeps a large Neofetch config for an archived upstream project.
Port the modules and presentation settings you use into a small Fastfetch config,
then remove the Neofetch config once the new output is checked.
[Package list](home/.chezmoidata/packages.yaml#L14) · [Neofetch config](home/dot_config/neofetch/config.conf#L1) · [Neofetch archive](https://github.com/dylanaraps/neofetch) · [Fastfetch configuration](https://github.com/fastfetch-cli/fastfetch/wiki/Configuration)

### 25. Share VS Code and Antigravity settings and bindings

The Windows and Linux VS Code settings are byte-for-byte identical.
Antigravity differs only in the type and value of `extensions.autoUpdate`,
and Windows adds debugger bindings to the otherwise largely shared keymap.
Use shared chezmoi templates for common settings and bindings with small app and platform overrides.
Preserve the intentional differences and render the generated files in CI.
[Linux VS Code settings](home/dot_config/Code/User/settings.json#L1) · [Windows VS Code settings](home/AppData/Roaming/Code/User/settings.json#L1) · [Antigravity override](home/dot_config/Antigravity/User/settings.json#L72) · [Windows debug bindings](home/AppData/Roaming/Code/User/keybindings.json#L23)

### 26. Share the POSIX shell environment

`.profile` and `.bash_profile` repeat the editor, pager, Perforce, fzf and PATH setup.
They have already drifted on the Android build-tools path and when it is added.
Define the shell-compatible environment once and source it before interactive tools initialize.
Keep WSL, work-machine and Bash-only logic in the corresponding Bash branch.
[POSIX profile](home/dot_profile#L11) · [Bash profile](home/dot_bash_profile.tmpl#L1)

### 27. Manage only the xplr and Podman settings you customize

The xplr file contains over 3,100 lines of a built-in configuration snapshot,
and the Podman file embeds hundreds of lines of default-setting commentary.
Use the shipped defaults as the baseline, then retain only the xplr overrides and active Podman settings that the setup needs.
Check the affected xplr modes and inspect the effective Podman configuration after trimming.
[xplr config](home/dot_config/xplr/init.lua#L1) · [Podman containers.conf](home/dot_config/containers/containers.conf#L18)

### 28. Remove stale and overlapping ignore rules

The work-mode ignore block names three PowerShell hooks absent from the checkout.
The Android-specific `Pictures/` and `.ollama/` exclusions are repeated in the WSL-or-Android block.
Remove the stale hook entries and consolidate overlapping conditions,
then compare rendered ignore rules for desktop Linux, WSL, Windows and Termux before and after.
[Chezmoi ignore template](home/.chezmoiignore.tmpl#L32)

### 29. Check the image under test before pushing it

The workflow publishes first and only checks the full image on main by running `chezmoi status` against the floating `latest` tag.
This leaves PRs and tagged releases without that runtime check and can test another run's image.
Load and smoke-test the candidate from the current checkout before publishing,
use the built image ID or digest,
and add one version or startup check for an essential CLI in each target.
[Image workflow](.github/workflows/build-and-push.yml#L58)

### 30. Narrow the Docker build context

The repo has no `.dockerignore`, so a local build can transmit unrelated files,
including Git metadata, LFS assets, or local agent state that the Dockerfile never reads.
Add a context allowlist matching the files the build actually consumes.
If the build starts copying `home/`, explicitly decide which wallpapers and encrypted assets belong in the image.
[Dockerfile package copy](Dockerfile#L29) · [Workflow build context](.github/workflows/build-and-push.yml#L58) · [Docker context documentation](https://docs.docker.com/build/concepts/context/#dockerignore-files)

## Documentation and wording

### 31. Fix the installation commands and platform labels

Change `chemzoi apply` to `chezmoi apply`.
Label the `sudo apt` installer snippet as a Debian/Ubuntu shell alternative and label the downloaded `linux_amd64.deb` as x86-64-specific.
In the troubleshooting notes, change `sudo apt instlal locale` to `sudo apt install locales` and describe choosing the locale by name.
[README installation](README.md#L34) · [README apply command](README.md#L78) · [Locale troubleshooting](docs/misc.md#L71)

### 32. Proofread the README, keybindings guide and comments

In the README, use “Managed with chezmoi,” “is defined,” “Prioritize apps that are easy to install,” and “required application or network connection.”
In the keybindings guide, use “list of keybindings,” “Prefer Vim-like bindings,” “Lazygit,” and “Yank means copy.”
Update the Z-row footnotes so Fold points to the folding-phone note and Suspend points to the sleep note.
Fix `evironment`, `Funtion`, `Brower`, and `Startship` in the configs.
When renaming the browser functions, update the `bhis` and `bmark` aliases together.
[README](README.md#L3) · [Keybindings guide](docs/keybindings.md#L3) · [Package list](home/.chezmoidata/packages.yaml#L3) · [PowerShell aliases](home/.chezmoitemplates/pwsh/Aliases.ps1.tmpl#L49) · [PowerShell functions](home/.chezmoitemplates/pwsh/functions.ps1#L407) · [PowerShell environment](home/.chezmoitemplates/pwsh/env.ps1.tmpl#L7)

## Verification

Reviewed the tracked configuration, scripts, workflows and documentation.
Ran Bash syntax checks on shell scripts and rendered hooks,
Lua syntax checks, structured config parsing where applicable,
i3 config validation, and the Podman Quadlet generator in dry-run mode.
Used temporary fixtures for WSL settings, Scoop first apply, Windows paths, Git rename history, ADB selection and the tmux popup failure.
Windows, WSL and Termux templates were exercised with simulated profile data on Linux.
Native runtime checks on those platforms and end-to-end image builds and releases remain unverified.
