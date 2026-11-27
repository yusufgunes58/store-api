$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

$Results = Join-Path $Root "results"
$JobFile = Join-Path $Root "k8s\k6\hpa-static-load-job.yaml"
$JobName = "hpa-static-load"

function Stop-Recorders {
    param($Metrics, $Hpa)

    foreach ($j in @($Metrics, $Hpa)) {
        if ($null -ne $j) {
            Stop-Job $j -ErrorAction SilentlyContinue
            Remove-Job $j -Force -ErrorAction SilentlyContinue
        }
    }
}

function Wait-HpaBaseline {
    param([string]$Stage)

    Write-Host "`nWaiting for one Ready replica: $Stage" -ForegroundColor Cyan
    $deadline = (Get-Date).AddSeconds(900)
    $stable = 0

    while ((Get-Date) -lt $deadline) {
        $h = & kubectl get hpa store-api -o json 2>$null
        $he = $LASTEXITCODE
        $d = & kubectl get deployment store-api -o json 2>$null
        $de = $LASTEXITCODE

        if ($he -eq 0 -and $de -eq 0) {
            $h = $h | ConvertFrom-Json
            $d = $d | ConvertFrom-Json

            $current = [int]$h.status.currentReplicas
            $desired = [int]$h.status.desiredReplicas
            $ready = [int]$d.status.readyReplicas
            $available = [int]$d.status.availableReplicas

            Write-Host "HPA current=$current desired=$desired; Ready=$ready available=$available"

            if ($current -eq 1 -and $desired -eq 1 -and $ready -eq 1 -and $available -eq 1) {
                $stable++
            } else {
                $stable = 0
            }

            if ($stable -ge 6) {
                Write-Host "One replica stable for 30 seconds." -ForegroundColor Green
                return
            }
        }

        Start-Sleep 5
    }

    throw "HPA did not return to one Ready replica within 15 minutes."
}

New-Item -ItemType Directory -Force -Path $Results | Out-Null

if (-not (Test-Path $JobFile)) { throw "Job YAML not found: $JobFile" }
if (-not (Test-Path ".\metrics-recorder.ps1")) { throw "metrics-recorder.ps1 missing." }
if (-not (Test-Path ".\hpa-recorder.ps1")) { throw "hpa-recorder.ps1 missing." }

& kubectl get configmap hpa-static-k6 | Out-Null
if ($LASTEXITCODE -ne 0) { throw "ConfigMap hpa-static-k6 not found." }

$h = (& kubectl get hpa store-api -o json) | ConvertFrom-Json
$cpu = $h.spec.metrics | Where-Object {
    $_.type -eq "Resource" -and $_.resource.name -eq "cpu"
} | Select-Object -First 1

if (
    $h.spec.minReplicas -ne 1 -or
    $h.spec.maxReplicas -ne 5 -or
    $cpu.resource.target.averageUtilization -ne 60
) {
    throw "HPA config must be min=1, max=5, CPU target=60%."
}

for ($i = 1; $i -le 3; $i++) {
    $p = "hpa-static-$i"
    foreach ($s in @(".txt", "-metrics.csv", "-state.csv")) {
        $f = Join-Path $Results "$p$s"
        if (Test-Path $f) { throw "File already exists: $f. Rename it before running." }
    }
}

Write-Host "`nHPA configuration verified: min=1, max=5, CPU=60%." -ForegroundColor Green

for ($run = 1; $run -le 3; $run++) {
    $prefix = "hpa-static-$run"
    $metrics = $null
    $hpa = $null

    $txtPath = Join-Path $Results "$prefix.txt"
    $jsonPath = Join-Path $Results "$prefix.json"
    $metricsPath = Join-Path $Results "$prefix-metrics.csv"
    $statePath = Join-Path $Results "$prefix-state.csv"

    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "HPA STATIC LOAD RUN $run / 3" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan

    try {
        Wait-HpaBaseline -Stage "before Run $run"

        $metrics = Start-Job -ArgumentList $Root, $metricsPath -ScriptBlock {
            param($r, $o)
            Set-Location $r
            & .\metrics-recorder.ps1 -DurationSeconds 1800 -IntervalSeconds 5 -OutputFile $o
        }

        $hpa = Start-Job -ArgumentList $Root, $statePath -ScriptBlock {
            param($r, $o)
            Set-Location $r
            & .\hpa-recorder.ps1 -DurationSeconds 1800 -IntervalSeconds 5 -OutputFile $o
        }

        Start-Sleep -Seconds 6

        & kubectl delete job $JobName --ignore-not-found=true --wait=true
        if ($LASTEXITCODE -ne 0) { throw "Could not remove previous Job." }

        & kubectl apply -f $JobFile
        if ($LASTEXITCODE -ne 0) { throw "Could not create test Job." }

        & kubectl wait --for=condition=complete "job/$JobName" --timeout=360s
        if ($LASTEXITCODE -ne 0) { throw "k6 Job failed or timed out in Run $run." }

        $log = & kubectl logs "job/$JobName" 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Could not retrieve k6 logs." }
        $log | Set-Content -Path $txtPath -Encoding utf8


        Write-Host "Run $run k6 results saved." -ForegroundColor Green

        Wait-HpaBaseline -Stage "after Run $run"

        Write-Host "Run $run completed successfully." -ForegroundColor Green
    }
    catch {
        Write-Host "Run $run failed: $($_.Exception.Message)" -ForegroundColor Red
        throw
    }
    finally {
        Stop-Recorders -Metrics $metrics -Hpa $hpa
        & kubectl delete job $JobName --ignore-not-found=true --wait=true | Out-Null
    }
}

Write-Host "`nALL THREE HPA STATIC LOAD RUNS COMPLETED." -ForegroundColor Green
Write-Host "Results: $Results"

