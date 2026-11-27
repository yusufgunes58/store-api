param(
    [int]$DurationSeconds = 240,
    [int]$IntervalSeconds = 5,
    [string]$OutputFile = ".\metrics.csv"
)

$endTime = (Get-Date).AddSeconds($DurationSeconds)
$firstWrite = -not (Test-Path $OutputFile)

Write-Host "Metric recording started..."
Write-Host "Interval: $IntervalSeconds seconds"
Write-Host "Output: $OutputFile"

while ((Get-Date) -lt $endTime) {
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")

    $nodeLines = kubectl top nodes --no-headers 2>$null

    if ($LASTEXITCODE -eq 0) {
        foreach ($line in $nodeLines) {
            $p = $line.Trim() -split '\s+'
            if ($p.Length -ge 5) {
                [PSCustomObject]@{
                    Timestamp = $timestamp
                    ResourceType = "Node"
                    Name = $p[0]
                    CPU = $p[1]
                    CPUPercent = $p[2]
                    Memory = $p[3]
                    MemoryPercent = $p[4]
                } | Export-Csv -Path $OutputFile -Append:(-not $firstWrite) -NoTypeInformation
                $firstWrite = $false
            }
        }
    }

    $podLines = kubectl top pods -n default --no-headers 2>$null

    if ($LASTEXITCODE -eq 0) {
        foreach ($line in $podLines) {
            $p = $line.Trim() -split '\s+'
            if ($p.Length -ge 3) {
                [PSCustomObject]@{
                    Timestamp = $timestamp
                    ResourceType = "Pod"
                    Name = $p[0]
                    CPU = $p[1]
                    CPUPercent = ""
                    Memory = $p[2]
                    MemoryPercent = ""
                } | Export-Csv -Path $OutputFile -Append:(-not $firstWrite) -NoTypeInformation
                $firstWrite = $false
            }
        }
    }

    Start-Sleep -Seconds $IntervalSeconds
}

Write-Host "Metric recording completed."
Write-Host "Saved to: $OutputFile"
