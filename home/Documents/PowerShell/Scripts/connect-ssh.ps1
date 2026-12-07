# Pick an SSH host from ~/.ssh/config with fzf and connect.
#
# Run directly (e.g. from the Windows Terminal "ssh" profile with -NoProfile)
# for a fast start. Dot-source it to get the Connect-SSH function without running it.

function Connect-SSH {
    if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
        Write-Error "fzf command is required but not found."
        return
    }

    $sshConfig = Join-Path $HOME ".ssh/config"
    if (-not (Test-Path $sshConfig)) {
        Write-Error "SSH config not found at $sshConfig"
        return
    }

    $sshHosts = Get-Content $sshConfig |
        Select-String '^\s*Host\s+(.+)$' |
        ForEach-Object { $_.Matches[0].Groups[1].Value -split '\s+' } |
        Where-Object { $_ -ne '*' } |
        Select-Object -Unique

    $selection = $sshHosts | fzf --layout=reverse --prompt="SSH Host> "

    if ($selection) {
        ssh $selection
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    Connect-SSH
}
