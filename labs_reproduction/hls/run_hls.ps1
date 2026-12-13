# run_hls.ps1 - Run run_hls.tcl jobs in a local work folder and copy the reports back
#   Usage: .\run_hls.ps1 A2 A3_S3 A3_S1
param([Parameter(ValueFromRemainingArguments=$true)][string[]]$Jobs)
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$work = Join-Path $env:TEMP 'gei1064_hls'
New-Item -ItemType Directory -Force $work | Out-Null
Set-Location $work
foreach ($j in $Jobs) {
    $env:HLS_JOB = $j
    & C:\Xilinx\Vitis_HLS\2022.2\bin\vitis_hls.bat -f (Join-Path $here 'run_hls.tcl') -l "log_$j.log" *> $null
    $dst = Join-Path $here "reports\$j"
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item "log_$j.log" $dst -Force
    $sol = Join-Path $work "prj_$j\sol"
    foreach ($d in 'syn\report', 'impl\report\vhdl', 'impl\vhdl\report') {
        $s = Join-Path $sol $d
        if (Test-Path $s) { Copy-Item "$s\*" $dst -Recurse -Force }
    }
    "== $j"
    Select-String -Path "log_$j.log" -Pattern '^ERROR|Estimated Fmax|Final II' | ForEach-Object { $_.Line }
}
