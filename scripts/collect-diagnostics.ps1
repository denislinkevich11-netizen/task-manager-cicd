#requires -Version 5.1
<#
    Collects diagnostic materials after a failed GitHub Actions test run.

    Used by the workflow step "Collect failure diagnostics"
    (individual task, variant 7, part 2). The collected directory is uploaded
    as the artifact "test-failure-diagnostics" only when the job fails.
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = (Get-Location).Path
)

$ErrorActionPreference = 'Continue'
$diag = Join-Path $RepoRoot 'target\ci-diagnostics'
New-Item -ItemType Directory -Force -Path $diag | Out-Null

function Copy-IfExists {
    param(
        [string]$Source,
        [string]$Destination
    )

    if (Test-Path $Source) {
        Copy-Item -Path $Source -Destination $Destination -Recurse -Force
        Write-Host "Copied: $Source"
    }
    else {
        Write-Host "Skipped (not found): $Source"
    }
}

# ---------------------------------------------------------------
# Environment and tool versions
# ---------------------------------------------------------------
$environmentFile = Join-Path $diag 'environment.txt'
$environmentLines = @()
$environmentLines += "Collected at : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss K')"
$environmentLines += "GITHUB_SHA   : $env:GITHUB_SHA"
$environmentLines += "GITHUB_REF   : $env:GITHUB_REF"
$environmentLines += "GITHUB_RUN_ID: $env:GITHUB_RUN_ID"
$environmentLines += "RUNNER_OS    : $env:RUNNER_OS"
$environmentLines += "RUNNER_NAME  : $env:RUNNER_NAME"
$environmentLines += ''
$environmentLines += '=== java -version ==='
$environmentLines += (& java -version 2>&1 | Out-String)
$environmentLines += '=== mvn -version ==='
$environmentLines += (& mvn -version 2>&1 | Out-String)
$environmentLines += '=== git --version ==='
$environmentLines += (& git --version 2>&1 | Out-String)
$environmentLines | Set-Content -Path $environmentFile -Encoding UTF8

# ---------------------------------------------------------------
# Maven build log and test reports
# ---------------------------------------------------------------
Copy-IfExists -Source (Join-Path $RepoRoot 'maven-build.log') -Destination $diag
Copy-IfExists -Source (Join-Path $RepoRoot 'target\surefire-reports') -Destination $diag
Copy-IfExists -Source (Join-Path $RepoRoot 'target\failsafe-reports') -Destination $diag
Copy-IfExists -Source (Join-Path $RepoRoot 'target\site\jacoco') -Destination $diag
Copy-IfExists -Source (Join-Path $RepoRoot 'target\site\surefire-report.html') -Destination $diag

# ---------------------------------------------------------------
# Summary of failed and errored tests
# ---------------------------------------------------------------
$failedTests = @()
$testFiles = @()
$testFiles += Get-ChildItem -Path (Join-Path $RepoRoot 'target\surefire-reports') -Filter 'TEST-*.xml' -ErrorAction SilentlyContinue
$testFiles += Get-ChildItem -Path (Join-Path $RepoRoot 'target\failsafe-reports') -Filter 'TEST-*.xml' -ErrorAction SilentlyContinue

foreach ($testFile in $testFiles) {
    try {
        [xml]$xml = Get-Content -Path $testFile.FullName
        $suiteName = $xml.testsuite.name
        foreach ($testCase in $xml.testsuite.testcase) {
            $problem = $null
            if ($null -ne $testCase.failure) {
                $problem = $testCase.failure
            }
            elseif ($null -ne $testCase.error) {
                $problem = $testCase.error
            }

            if ($null -ne $problem) {
                $message = $problem.message
                if ([string]::IsNullOrWhiteSpace($message)) {
                    $message = $problem.InnerText
                }
                $failedTests += "$suiteName#$($testCase.name): $message"
            }
        }
    }
    catch {
        $failedTests += "Could not parse $($testFile.FullName): $($_.Exception.Message)"
    }
}

$failedFile = Join-Path $diag 'failed-tests.txt'
if ($failedTests.Count -eq 0) {
    'No failed or errored tests were found in the Surefire/Failsafe XML reports.' |
        Set-Content -Path $failedFile -Encoding UTF8
}
else {
    $failedTests | Set-Content -Path $failedFile -Encoding UTF8
}

# ---------------------------------------------------------------
# Human-readable summary
# ---------------------------------------------------------------
$summaryFile = Join-Path $diag 'summary.txt'
$summary = @()
$summary += 'CI failure diagnostics'
$summary += '====================='
$summary += "Commit : $env:GITHUB_SHA"
$summary += "Branch : $env:GITHUB_REF"
$summary += "Run    : $env:GITHUB_RUN_ID"
$summary += ''
$summary += "Failed/errored tests: $($failedTests.Count)"
$summary += 'See failed-tests.txt, environment.txt, Maven reports and maven-build.log.'
$summary | Set-Content -Path $summaryFile -Encoding UTF8

Write-Host "Diagnostics collected in: $diag"
exit 0
