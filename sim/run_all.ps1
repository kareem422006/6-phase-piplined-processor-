# Full regression driver for Windows (PowerShell 5.1).
#   .\sim\run_all.ps1 -Tool ghdl   -Std 93     # GHDL, strict VHDL-1993
#   .\sim\run_all.ps1 -Tool modelsim -Std 93   # ModelSim vcom -93 / vsim
#   .\sim\run_all.ps1 -Tool ghdl   -Std 08     # (reference only)
# Run from anywhere; the script cd's to the repository root.
param(
  [ValidateSet('ghdl', 'modelsim')] [string] $Tool = 'ghdl',
  [ValidateSet('93', '08')] [string] $Std = '93',
  [ValidateSet('false', 'true')] [string] $DynamicBp = 'false',
  [string] $WorkDir = ''
)

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
if ($WorkDir -eq '') { $WorkDir = Join-Path $root ("build_{0}_{1}" -f $Tool, $Std) }
if (Test-Path $WorkDir) { Remove-Item -Recurse -Force $WorkDir }
New-Item -ItemType Directory -Path $WorkDir | Out-Null

$files = Get-Content 'sim/compile_order.txt' | Where-Object { $_.Trim() -ne '' }
$unitTbs = @(
  'tb_reg_en', 'tb_mux2', 'tb_mux4', 'tb_adder_n', 'tb_input_sync', 'tb_edge_detect',
  'tb_unified_ram', 'tb_pc_unit', 'tb_ram_addr_mux', 'tb_if_id_reg',
  'tb_dec_sel', 'tb_decoder', 'tb_reg_file', 'tb_sign_zero_ext', 'tb_ctrl_flush', 'tb_id_ex1_reg',
  'tb_hazard_unit', 'tb_issue_fsm', 'tb_swap_sequencer', 'tb_int_reset_fsm', 'tb_vector_gen', 'tb_fwd_unit', 'tb_branch_predictor',
  'tb_alu_ctrl', 'tb_alu', 'tb_ex1_ex2_reg', 'tb_ex1_stage',
  'tb_branch_unit', 'tb_ccr_unit', 'tb_sp_unit', 'tb_ea_adder', 'tb_ex2_mem_reg', 'tb_ex2_stage',
  'tb_mem_wb_reg', 'tb_wb_stage'
)

$fail = 0
$sw = [Diagnostics.Stopwatch]::StartNew()

function Run-Tb([string] $tb, [string[]] $gen) {
  if ($Tool -eq 'ghdl') {
    $null = & ghdl -e "--std=$Std" "--workdir=$WorkDir" $tb 2>&1
    if ($LASTEXITCODE -ne 0) { return "ELAB_FAIL" }
    return (& ghdl -r "--std=$Std" "--workdir=$WorkDir" $tb @gen 2>&1 | Out-String)
  } else {
    $g = @()
    foreach ($x in $gen) { $g += $x }
    return (& vsim -c -lib $WorkDir @g "work.$tb" -do "run -all; quit -f" 2>&1 | Out-String)
  }
}

# ---- 1. compile -----------------------------------------------------------
$totalSteps = if ($Tool -eq 'ghdl') { 4 } else { 3 }
Write-Host "=== [1/$totalSteps] Compiling ($Tool, std $Std) ==="
if ($Tool -eq 'modelsim') {
  & vlib $WorkDir | Out-Null
  & vmap work $WorkDir | Out-Null
}
$compileFail = 0
foreach ($f in $files) {
  if ($Tool -eq 'ghdl') {
    $out = (& ghdl -a "--std=$Std" "--workdir=$WorkDir" $f 2>&1 | ForEach-Object { $_.ToString() }) -join "`n"
    $rc = $LASTEXITCODE
  } else {
    $out = (& vcom "-$Std" -work $WorkDir $f 2>&1 | ForEach-Object { $_.ToString() }) -join "`n"
    $rc = $LASTEXITCODE
    if ($out -match '\*\* Error') { $rc = 1 }
  }
  if ($rc -ne 0 -or $out -match 'warning:|\*\* Warning') {
    Write-Host "[$f]"; Write-Host $out
  }
  if ($rc -ne 0) { Write-Host "COMPILE FAIL: $f"; $compileFail++ }
}
if ($compileFail -gt 0) { Write-Host "$compileFail file(s) failed to compile"; exit 2 }

# ---- 2. unit testbenches ---------------------------------------------------
Write-Host "=== [2/$totalSteps] Unit testbenches ==="
foreach ($tb in $unitTbs) {
  $ent = $tb.Substring(3)
  $out = Run-Tb $tb @()
  if ($out -match "TB_RESULT $ent PASS") { Write-Host "PASS  $tb" }
  else { Write-Host "FAIL  $tb"; Write-Host $out; $fail++ }
}

# ---- 3. programs -----------------------------------------------------------
Write-Host "=== [3/$totalSteps] tb_processor on all asm/mem/*.mem ==="
foreach ($m in (Get-ChildItem 'asm/mem/*.mem' | Sort-Object Name)) {
  $base = $m.BaseName
  if ($Tool -eq 'ghdl') {
    $gen = @("-gPROG_MEM=asm/mem/$base.mem", "-gPROG_EXP=asm/exp/$base.exp", "-gENABLE_DYNAMIC_BP=$DynamicBp")
  } else {
    $gen = @("-gPROG_MEM=asm/mem/$base.mem", "-gPROG_EXP=asm/exp/$base.exp", "-gENABLE_DYNAMIC_BP=$DynamicBp")
  }
  $out = Run-Tb 'tb_processor' $gen
  $cyc = ''
  if ($out -match 'TB_CYCLES (\d+)') { $cyc = $Matches[1] }
  if ($out -match 'TB_RESULT processor PASS') { Write-Host ("PASS  {0,-24} cycles={1}" -f $base, $cyc) }
  else { Write-Host "FAIL  $base"; Write-Host $out; $fail++ }
}

if ($Tool -eq 'ghdl') {
  Write-Host "=== [4/$totalSteps] GHDL synthesis check (processor, std $Std) ==="
  $sout = (& ghdl --synth "--std=$Std" "--workdir=$WorkDir" "-gENABLE_DYNAMIC_BP=$DynamicBp" processor 2>&1 | ForEach-Object { $_.ToString() }) -join "`n"
  if ($LASTEXITCODE -ne 0) {
    Write-Host "SYNTH FAIL"; Write-Host $sout; $fail++
  } else {
    $notes = ($sout -split "`n") | Where-Object { $_ -match 'note:|warning:|error:' }
    foreach ($n in $notes) { Write-Host $n }
    Write-Host "PASS  ghdl --synth --std=$Std processor"
  }
}

$sw.Stop()
Write-Host ("Elapsed {0:N1}s  failures={1}" -f $sw.Elapsed.TotalSeconds, $fail)
if ($fail -eq 0) { Write-Host 'ALL_REGRESSION_PASS'; exit 0 } else { exit 1 }
