# Runs only the game-free probes. Never starts or stops the game, launcher or other processes.
param([string]$Toolkit = $PSScriptRoot, [switch]$CollectOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Toolkit).Path
$logs = Join-Path $root 'analysis/native'
[IO.Directory]::CreateDirectory($logs) | Out-Null

function Write-Diagnostic([string]$Line) {
    $message = [DateTime]::UtcNow.ToString('o') + ' ' + $Line
    [IO.File]::AppendAllText((Join-Path $logs 'probe.log'), $message + [Environment]::NewLine)
    Write-Host $message
}

function Invoke-GraphicsProbe([string]$Mode, [string]$Backend, [string]$Gpu) {
    $exe = Join-Path $root "probe-$Mode.exe"
    Write-Diagnostic "starting $Mode --backend $Backend --gpu $Gpu"
    try {
        $child = Start-Process -FilePath $exe -WorkingDirectory $root -PassThru -ArgumentList @('--backend', $Backend, '--gpu', $Gpu)
        Write-Diagnostic "pid=$($child.Id)"
        if (!$child.WaitForExit(60000)) {
            Write-Diagnostic "60s timeout pid=$($child.Id), stopping this probe only"
            if (!$child.HasExited) { $child.Kill() }
            $child.WaitForExit(5000) | Out-Null
        } else {
            Write-Diagnostic ('exit=0x{0:X8}' -f $child.ExitCode)
        }
    } catch {
        Write-Diagnostic "probe error $($_.Exception.Message)"
    } finally {
        if ($child) { $child.Dispose() }
    }
}

if (!$CollectOnly) {
    Write-Diagnostic "Windows=$([Environment]::OSVersion.Version) x64=$([Environment]::Is64BitProcess) cwd=$root"
    $missing = @()
    foreach ($dll in 'SDL3.dll','webgpu_dawn.dll','dxcompiler.dll','dxil.dll','libgcc_s_seh-1.dll',
                     'libstdc++-6.dll','libwinpthread-1.dll','libpng16.dll','libsqlite3-0.dll','libxxhash.dll',
                     'libbz2-1.dll','libz-1.dll','libzstd.dll','zlib1.dll','VCRUNTIME140.dll','VCRUNTIME140_1.dll',
                     'MSVCP140.dll','MSVCP140_ATOMIC_WAIT.dll') {
        $path = Join-Path $root $dll
        if (!(Test-Path -LiteralPath $path)) { $path = Join-Path ([Environment]::SystemDirectory) $dll }
        if (Test-Path -LiteralPath $path) {
            Write-Diagnostic "$dll $((Get-Item -LiteralPath $path).VersionInfo.FileVersion)"
        } else {
            $missing += $dll
            Write-Diagnostic "missing $dll (toolkit and system directory)"
        }
    }
    if ($missing.Count) {
        Write-Diagnostic 'Verifique a extracao do ZIP e o Microsoft Visual C++ Redistributable x64.'
    } else {
        Invoke-GraphicsProbe 'control' 'auto' 'fast'
        foreach ($backend in 'auto','d3d12','vulkan','d3d11') { Invoke-GraphicsProbe 'patched' $backend 'fast' }
        Invoke-GraphicsProbe 'patched' 'auto' 'low'
    }
}

# Use an allowlist. Never attach the disc, settings, saves, binaries, dumps, screenshots or online data files.
$files = @()
foreach ($name in 'probe.log','launcher.log','startup.log','run-window.txt','run-window-frames.txt') {
    $path = Join-Path $logs $name
    if (Test-Path -LiteralPath $path -PathType Leaf) { $files += $path }
}
if ($files.Count) {
    $zip = Join-Path $root ('Relatorios-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.zip')
    Compress-Archive -LiteralPath $files -DestinationPath $zip
    Write-Host "Relatorios locais: $zip"
    Write-Host 'Confira os caminhos e dados pessoais antes de compartilhar.'
} else {
    Write-Host 'Nenhum relatorio encontrado. Execute Diagnostico.cmd primeiro.'
}
