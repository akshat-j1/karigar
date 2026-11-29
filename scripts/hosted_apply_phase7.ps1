$ErrorActionPreference = 'Stop'
$runner = Join-Path $PSScriptRoot 'hosted_apply_phase7.py'
if (Get-Command python -ErrorAction SilentlyContinue) {
    & python $runner @args
} else {
    & py -3 $runner @args
}
exit $LASTEXITCODE
