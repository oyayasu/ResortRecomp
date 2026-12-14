# Compile two game-free probes against a fresh diagnostic toolkit and the pinned headers.
param(
    [string]$Toolkit = "$PSScriptRoot\..\exports\ResortRecomp",
    [string]$Aurora = "$PSScriptRoot\..\third_party\aurora",
    [string]$Sdl = "$Aurora\build-mingw\_deps\sdl3_prebuilt-src"
)
$ErrorActionPreference = 'Stop'
$src = (Resolve-Path "$PSScriptRoot\..\native").Path
$root = (Resolve-Path -LiteralPath $Toolkit).Path
$previous = $env:PATH
Push-Location -LiteralPath $root
try {
    $env:PATH = "$root\builder\toolchain\bin;$previous"
    $obj = 'work/probe'
    New-Item -ItemType Directory -Force $obj | Out-Null
    $common = '--sysroot=builder/toolchain', '-O2', '-Wall', "-I$src/src"
    & gcc @common -c "$src/tools/startup_probe.c" -o "$obj/probe.o"
    if ($LASTEXITCODE) { throw 'startup_probe.c' }
    & gcc @common -c "$src/src/startup.c" -o "$obj/startup.o"
    if ($LASTEXITCODE) { throw 'startup.c' }
    foreach ($mode in 'patched','control') {
        $extra = @()
        if ($mode -eq 'control') { $extra += '-DRR_ORIGINAL_SYSTEM_INFO' }
        & g++ @common @extra '-std=c++20' -DAURORA -DAURORA_ENABLE_GX '-DREVOLUTION=1' '-DTARGET_PC=1' -DWEBGPU_DAWN `
            "-I$Aurora/include" "-I$Sdl/include" -c "$src/src/aurora_glue.cpp" -o "$obj/glue.o"
        if ($LASTEXITCODE) { throw 'aurora_glue.cpp' }
        & g++ '--sysroot=builder/toolchain' -o "probe-$mode.exe" "$obj/probe.o" "$obj/startup.o" "$obj/glue.o" `
            -Lbuilder/lib '-Wl,-u,WinMain' '-Wl,--stack,67108864' '@builder/lib/link.rsp' `
            -lhid -lsetupapi -lwinmm -lws2_32 -lole32 -lwindowscodecs -lm
        if ($LASTEXITCODE) { throw "link probe-$mode" }
    }
    Copy-Item "$PSScriptRoot/diagnose-startup.ps1","$src/toolkit/Diagnostico.cmd","$src/toolkit/Coletar.cmd" $root
} finally {
    $env:PATH = $previous
    Pop-Location
}
