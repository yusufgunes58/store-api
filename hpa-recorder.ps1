param(
    [int]$DurationSeconds = 600,
    [int]$IntervalSeconds = 5,
    [string]$OutputFile = ".\results\hpa-state.csv"
)

$endTime = (Get-Date).AddSeconds($DurationSeconds)
$firstWrite = -not (Test-Path $OutputFile)

Write-Host "HPA recording started..."
Write-Host "Interval: $IntervalSeconds seconds"
Write-Host "Output: $OutputFile"

while ((Get-Date) -lt $endTime) {
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $json = kubectl get hpa store-api -o json 2>$null

    if ($LASTEXITCODE -eq 0 -and $json) {
        $hpa = $json | ConvertFrom-Json

        $cpuMetric = $hpa.status.currentMetrics |
            Where-Object {
                $_.type -eq "Resource" -and $_.resource.name -eq "cpu"
            } |
            Select-Object -First 1

        $targetMetric = $hpa.spec.metrics |
            Where-Object {
                $_.type -eq "Resource" -and $_.resource.name -eq "cpu"
            } |
            Select-Object -First 1

        $currentCPU = $null
        $targetCPU = $null

        if ($cpuMetric) {
            $currentCPU = $cpuMetric.resource.current.averageUtilization
        }

        if ($targetMetric) {
            $targetCPU = $targetMetric.resource.target.averageUtilization
        }

        [PSCustomObject]@{
            Timestamp = $timestamp
            CurrentReplicas = $hpa.status.currentReplicas
            DesiredReplicas = $hpa.status.desiredReplicas
            CurrentCPUPercent = $currentCPU
            TargetCPUPercent = $targetCPU
            MinReplicas = $hpa.spec.minReplicas
            MaxReplicas = $hpa.spec.maxReplicas
        } | Export-Csv -Path $OutputFile -Append:(-not $firstWrite) -NoTypeInformation

        $firstWrite = $false
    }

    Start-Sleep -Seconds $IntervalSeconds
}

Write-Host "HPA recording completed."
Write-Host "Saved to: $OutputFile"
