param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 65535)]
    [int]$Port
)

function Get-ListenerProcessIds {
    param([int]$LocalPort)

    $connections = @(Get-NetTCPConnection -State Listen -ErrorAction Stop |
        Where-Object { $_.LocalPort -eq $LocalPort })
    return @($connections | Select-Object -ExpandProperty OwningProcess -Unique)
}

$listenerIds = @(Get-ListenerProcessIds -LocalPort $Port)
if ($listenerIds.Count -gt 0) {
    [Console]::Error.WriteLine("Metro port $Port is already in use:")
    foreach ($processId in $listenerIds) {
        $process = Get-Process -Id $processId -ErrorAction SilentlyContinue
        $processName = if ($process) { $process.ProcessName } else { "process exited" }
        [Console]::Error.WriteLine("  PID $processId ($processName)")
    }

    [Console]::Error.Write("Stop the process using port ${Port}? [y/N]: ")
    $answer = [Console]::ReadLine()
    if ($answer -match '^\s*y(es)?\s*$') {
        $protectedListener = @($listenerIds | Where-Object { $_ -le 4 }).Count -gt 0
        if ($protectedListener) {
            [Console]::Error.WriteLine("A protected system process owns this port and cannot be stopped by this runner.")
        }
        else {
            foreach ($processId in $listenerIds) {
                if (Get-Process -Id $processId -ErrorAction SilentlyContinue) {
                    Stop-Process -Id $processId -Force -ErrorAction Stop
                }
            }

            for ($attempt = 0; $attempt -lt 10; $attempt++) {
                if (@(Get-ListenerProcessIds -LocalPort $Port).Count -eq 0) {
                    break
                }
                Start-Sleep -Milliseconds 500
            }
        }
    }

    if (@(Get-ListenerProcessIds -LocalPort $Port).Count -gt 0) {
        [Console]::Error.WriteLine("Choose another free Metro port instead.")
        while ($true) {
            [Console]::Error.Write("Port to use [8082]: ")
            $alternateInput = [Console]::ReadLine()
            if ($null -eq $alternateInput) {
                exit 1
            }

            $alternatePort = 8082
            if (-not [string]::IsNullOrWhiteSpace($alternateInput) -and
                (-not [int]::TryParse($alternateInput, [ref]$alternatePort) -or
                    $alternatePort -lt 1 -or $alternatePort -gt 65535)) {
                [Console]::Error.WriteLine("Enter a port number from 1 to 65535.")
                continue
            }

            if (@(Get-ListenerProcessIds -LocalPort $alternatePort).Count -gt 0) {
                [Console]::Error.WriteLine("Port $alternatePort is also in use. Choose another.")
                continue
            }

            $Port = $alternatePort
            break
        }
    }
}

Write-Output $Port
