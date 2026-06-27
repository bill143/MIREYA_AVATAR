<#
  run_build.ps1 — STEP 0 recon + clones for MIREYA_AVATAR hero-avatar build.
  RUN ON THE RTX 5080 DESKTOP. Will hard-abort on the wrong machine.

  What it does (safe, no model runs):
    0. Verify NVIDIA RTX 5080 + CUDA 12.8+ (Blackwell sm_120). Abort if not.
    1. Verify input\source.jpg present.
    2. Create conda env 'mireya' (Python 3.10) if missing.
    3. Install PyTorch cu128 + set TORCH_CUDA_ARCH_LIST=12.0.
    4. Clone LAM, TRELLIS, DiffusionLight.
  It does NOT run each repo's installer — those vary; follow BUILD.md STEP 1-5
  and each repo's real README after this.

  Usage:  powershell -ExecutionPolicy Bypass -File .\run_build.ps1
#>

$ErrorActionPreference = 'Stop'
function Die($m){ Write-Host "ABORT: $m" -ForegroundColor Red; exit 1 }
function Ok($m){ Write-Host "OK: $m" -ForegroundColor Green }
function Step($m){ Write-Host "`n=== $m ===" -ForegroundColor Cyan }

# Self-locating: $Root = wherever this script lives (the repo checkout).
# Dep repos clone as siblings next to the project folder.
$Root   = $PSScriptRoot
$DevDir = Split-Path $Root -Parent
Write-Host "Project root: $Root"
Write-Host "Deps dir:     $DevDir"

# ---- STEP 0: GPU + CUDA gate -------------------------------------------------
Step 'STEP 0  GPU / CUDA gate'

$smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if (-not $smi) { Die 'nvidia-smi not found. No NVIDIA GPU / driver. Wrong machine (this is not the 5080).' }

$gpu = (& nvidia-smi --query-gpu=name --format=csv,noheader) -join ', '
Write-Host "GPU: $gpu"
if ($gpu -notmatch '5080') {
  Write-Host "WARNING: expected RTX 5080, found '$gpu'." -ForegroundColor Yellow
  $ans = Read-Host 'Continue anyway? (y/N)'
  if ($ans -ne 'y') { Die 'Stopped — GPU is not a 5080.' }
} else { Ok "RTX 5080 detected" }

$nvcc = Get-Command nvcc -ErrorAction SilentlyContinue
if (-not $nvcc) { Die 'nvcc not found. Install CUDA Toolkit 12.8+ (Blackwell sm_120 needs >=12.8).' }
$verLine = (& nvcc --version | Select-String 'release')
if ($verLine -match 'release (\d+)\.(\d+)') {
  $maj=[int]$Matches[1]; $min=[int]$Matches[2]
  Write-Host "CUDA: $maj.$min"
  if ($maj -lt 12 -or ($maj -eq 12 -and $min -lt 8)) {
    Die "CUDA $maj.$min too old. Blackwell sm_120 needs CUDA 12.8+. Upgrade toolkit."
  }
  Ok "CUDA $maj.$min OK for Blackwell"
} else { Die 'Could not parse nvcc version.' }

# ---- STEP 0.1: source photo --------------------------------------------------
if (-not (Test-Path "$Root\input\source.jpg")) { Die "Missing $Root\input\source.jpg" }
Ok 'source.jpg present'

# ---- STEP 0.2: conda env -----------------------------------------------------
Step 'Python env (conda mireya / py3.10)'
$conda = Get-Command conda -ErrorAction SilentlyContinue
if (-not $conda) { Die 'conda not found. Install Miniconda/Anaconda, reopen shell, rerun.' }
$envs = & conda env list
if ($envs -match '^\s*mireya\s') { Ok "env 'mireya' exists" }
else { Write-Host "creating env 'mireya'..."; & conda create -n mireya python=3.10 -y; Ok "env created" }

# ---- STEP 0.3: PyTorch cu128 + arch flag ------------------------------------
Step 'PyTorch cu128 + sm_120 arch flag'
[Environment]::SetEnvironmentVariable('TORCH_CUDA_ARCH_LIST','12.0','User')
$env:TORCH_CUDA_ARCH_LIST = '12.0'
Ok 'TORCH_CUDA_ARCH_LIST=12.0 set (User scope + this session)'
Write-Host 'Installing torch cu128 into mireya...'
& conda run -n mireya pip install --index-url https://download.pytorch.org/whl/cu128 torch torchvision
Write-Host 'Verifying CUDA visible to torch...'
& conda run -n mireya python -c "import torch;print('torch',torch.__version__,'cuda',torch.cuda.is_available(),torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'NO CUDA')"

# ---- STEP 1: clones ----------------------------------------------------------
Step 'Clone repos'
function CloneIf($url,$dir,$recursive){
  if (Test-Path $dir) { Ok "exists: $dir" }
  else {
    if ($recursive) { & git clone --recursive $url $dir }
    else { & git clone $url $dir }
    Ok "cloned: $dir"
  }
}
CloneIf 'https://github.com/aigc3d/LAM.git'                 "$DevDir\LAM"           $true
CloneIf 'https://github.com/microsoft/TRELLIS'              "$DevDir\TRELLIS"       $false
CloneIf 'https://github.com/DiffusionLight/DiffusionLight'  "$DevDir\DiffusionLight" $false

Step 'DONE — recon + clones complete'
Write-Host @"
Next (manual, per real READMEs — see BUILD.md):
  conda activate mireya
  STEP 1  $DevDir\LAM            -> follow LAM README install
  STEP 2  run LAM on $Root\input\source.jpg  -> GATE: face recognizable?
  STEP 3  hero render of head
  STEP 4  $DevDir\TRELLIS        -> image->3D body, baked garment, composite + neck seam
  STEP 5  $DevDir\DiffusionLight -> HDRI -> Blender Cycles render -> $Root\output\
  STEP 6  fidelity report (tier + cause for anything below standard)
"@ -ForegroundColor Cyan
