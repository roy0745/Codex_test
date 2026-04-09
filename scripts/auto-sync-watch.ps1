param(
    [int]$DebounceSeconds = 8
)

$ErrorActionPreference = "Stop"

$projectRoot = (Get-Location).Path
$syncScript = Join-Path $projectRoot "scripts\sync-github.ps1"

if (-not (Test-Path -LiteralPath $syncScript)) {
    throw "Missing sync script at '$syncScript'."
}

$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $projectRoot
$watcher.IncludeSubdirectories = $true
$watcher.EnableRaisingEvents = $true
$watcher.NotifyFilter = [System.IO.NotifyFilters]'FileName, DirectoryName, LastWrite'
$watcher.Filter = "*.*"

$script:lastEvent = Get-Date "2000-01-01"

$action = {
    $changedPath = $Event.SourceEventArgs.FullPath

    if ($changedPath -like "*.git*") {
        return
    }

    $script:lastEvent = Get-Date
}

$registrations = @(
    Register-ObjectEvent -InputObject $watcher -EventName Changed -Action $action
    Register-ObjectEvent -InputObject $watcher -EventName Created -Action $action
    Register-ObjectEvent -InputObject $watcher -EventName Deleted -Action $action
    Register-ObjectEvent -InputObject $watcher -EventName Renamed -Action $action
)

Write-Host "Watching '$projectRoot' for changes. Press Ctrl+C to stop."

try {
    while ($true) {
        Start-Sleep -Seconds 2
        $elapsed = (Get-Date) - $script:lastEvent

        if ($script:lastEvent.Year -eq 2000 -or $elapsed.TotalSeconds -lt $DebounceSeconds) {
            continue
        }

        & $syncScript
        $script:lastEvent = Get-Date "2000-01-01"
    }
} finally {
    foreach ($registration in $registrations) {
        Unregister-Event -SourceIdentifier $registration.Name -ErrorAction SilentlyContinue
        Remove-Job -Id $registration.Id -Force -ErrorAction SilentlyContinue
    }

    $watcher.Dispose()
}
