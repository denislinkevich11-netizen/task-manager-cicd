#requires -Version 5.1
<#
    Prints JaCoCo coverage metrics and enforces the minimum line coverage.

    Used by the Jenkins stage "Coverage Gate" (individual task, variant 7,
    part 1). The same threshold is configured in pom.xml for the JaCoCo
    "check" goal, so the quality gate also works when a developer runs
    "mvn clean verify" locally.
#>
[CmdletBinding()]
param(
    [double]$Minimum = 0.80,
    [string]$CsvPath = 'target/site/jacoco/jacoco.csv'
)

$ErrorActionPreference = 'Stop'
$invariant = [System.Globalization.CultureInfo]::InvariantCulture

if (-not (Test-Path $CsvPath)) {
    Write-Host "ERROR: JaCoCo CSV report was not found: $CsvPath"
    Write-Host "Run 'mvn clean verify' before the coverage gate."
    exit 1
}

$rows = Import-Csv -Path $CsvPath
if (-not $rows -or $rows.Count -eq 0) {
    Write-Host "ERROR: JaCoCo CSV report is empty: $CsvPath"
    exit 1
}

$instructionMissed = 0
$instructionCovered = 0
$branchMissed = 0
$branchCovered = 0
$lineMissed = 0
$lineCovered = 0

foreach ($row in $rows) {
    $instructionMissed += [int]$row.INSTRUCTION_MISSED
    $instructionCovered += [int]$row.INSTRUCTION_COVERED
    $branchMissed += [int]$row.BRANCH_MISSED
    $branchCovered += [int]$row.BRANCH_COVERED
    $lineMissed += [int]$row.LINE_MISSED
    $lineCovered += [int]$row.LINE_COVERED
}

$instructionTotal = $instructionMissed + $instructionCovered
$branchTotal = $branchMissed + $branchCovered
$lineTotal = $lineMissed + $lineCovered

$instructionRatio = if ($instructionTotal -gt 0) { $instructionCovered / $instructionTotal } else { 0.0 }
$branchRatio = if ($branchTotal -gt 0) { $branchCovered / $branchTotal } else { 0.0 }
$lineRatio = if ($lineTotal -gt 0) { $lineCovered / $lineTotal } else { 0.0 }

Write-Host '=== JaCoCo coverage gate ==='
Write-Host ([string]::Format($invariant, 'Instructions : {0:P1} ({1} / {2})',
    $instructionRatio, $instructionCovered, $instructionTotal))
Write-Host ([string]::Format($invariant, 'Branches     : {0:P1} ({1} / {2})',
    $branchRatio, $branchCovered, $branchTotal))
Write-Host ([string]::Format($invariant, 'Lines        : {0:P1} ({1} / {2})',
    $lineRatio, $lineCovered, $lineTotal))
Write-Host ([string]::Format($invariant, 'Required line: {0:P1}', $Minimum))

if ($lineRatio -lt $Minimum) {
    Write-Host ([string]::Format($invariant,
        'ERROR: line coverage {0:P1} is below the required minimum {1:P1}.',
        $lineRatio, $Minimum))
    exit 1
}

Write-Host 'OK: line coverage meets the required minimum.'
exit 0
