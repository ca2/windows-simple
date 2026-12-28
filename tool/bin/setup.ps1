# Windows Simple, Debug x64. Run setup.cmd from the repository root.
[CmdletBinding()]
param([switch]$NoOpen)

$ErrorActionPreference = 'Stop'
function Invoke-Checked([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed (exit $LASTEXITCODE). See the first error above." }
}

# Limit compiler and Git settings to this run and the IDE it launches.
$names = 'PATH','CL','GIT_CONFIG_COUNT','GIT_TERMINAL_PROMPT','GCM_INTERACTIVE',
    'OPERATING_SYSTEM_TOOL_FOLDER','PROJECT_ROOT_FOLDER'
$offset = [int]$env:GIT_CONFIG_COUNT
foreach ($index in $offset,($offset+1)) { $names += "GIT_CONFIG_KEY_$index","GIT_CONFIG_VALUE_$index" }
$saved = @{}
foreach ($name in $names) { $saved[$name] = [Environment]::GetEnvironmentVariable($name) }

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Push-Location -LiteralPath $projectRoot
try {
    $git = (Get-Command git.exe -ErrorAction SilentlyContinue).Source
    $bash = if ($git) { Join-Path (Split-Path (Split-Path $git)) 'bin\bash.exe' }
    if (!$bash -or !(Test-Path -LiteralPath $bash)) { throw 'Install Git for Windows including Git Bash, then reopen PowerShell.' }
    $vs = $null
    $whereVS = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path $whereVS) {
        $vs = & $whereVS -latest -products '*' -version '[18.0,19.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 Microsoft.VisualStudio.Component.CoreEditor -property installationPath
    }
    if (!$vs) { throw 'Install Visual Studio 2026 with Desktop development with C++ and a Windows SDK.' }
    $msbuild = Join-Path $vs 'MSBuild\Current\Bin\amd64\MSBuild.exe'
    $ide = Join-Path $vs 'Common7\IDE\devenv.exe'
    $kits = Get-ItemPropertyValue 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots' KitsRoot10 -ErrorAction SilentlyContinue
    if (!$kits -or !(Test-Path "$kits\Lib\*\um\x64\kernel32.lib")) { throw 'Install a Windows SDK in Visual Studio Installer.' }

    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'Never'
    foreach ($key in 'core.longpaths','core.symlinks') {
        [Environment]::SetEnvironmentVariable("GIT_CONFIG_KEY_$offset",$key)
        [Environment]::SetEnvironmentVariable("GIT_CONFIG_VALUE_$offset",'true')
        $offset++
    }
    $env:GIT_CONFIG_COUNT = "$offset"
    $tools = Join-Path $env:USERPROFILE 'code\operating_system\tool'
    if (!(Test-Path -LiteralPath $tools)) {
        Write-Host 'Installing the shared Windows tools for this user...'
        Invoke-Checked $git @('clone','--quiet','--depth','1','--recurse-submodules','https://github.com/ca2/windows-tool.git',$tools)
    }
    $helper = Join-Path $tools 'bin\x64\application_build_helper.exe'
    if (!(Test-Path "$tools\posix\shell") -or !(Test-Path $helper)) {
        throw "Incomplete shared tools at $tools. Check the posix submodule and Windows x64 helper."
    }
    $env:OPERATING_SYSTEM_TOOL_FOLDER = $tools
    $env:PROJECT_ROOT_FOLDER = $projectRoot
    $env:PATH = "$tools\bin;$tools\bin\x64;$env:PATH"
    $env:CL = "$env:CL /utf-8".Trim()
    Write-Host 'Preparing the project and its submodules...'
    Invoke-Checked $bash @('--noprofile','--norc','tool/setup')

    $solution = Join-Path $projectRoot 'solution-windows\simple.sln'
    $out = Join-Path $projectRoot 'build\windows\x64\Debug'
    $sdk = Join-Path (Split-Path $projectRoot) 'operating_system\storage-windows\x64\Debug\binary'
    $log = Join-Path $projectRoot '_project_root_instance\setup.log'
    $buildArgs = @($solution,'/t:Build','/m:4','/nr:false','/nologo','/p:Configuration=Debug','/p:Platform=x64',
        '/clp:ErrorsOnly;Summary',"/flp:LogFile=$log;Verbosity=minimal")
    Write-Host 'Building Simple Drawing and downloading the packages requested by ca2...'
    Write-Host "Build log: $log"
    Invoke-Checked $msbuild $buildArgs

    # The ca2 copy step can run before the first package download.
    function Get-RuntimeHash([string]$Path) {
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $stream = [IO.File]::OpenRead($Path)
            try { [Convert]::ToBase64String($sha.ComputeHash($stream)) }
            finally { $stream.Dispose() }
        } finally { $sha.Dispose() }
    }
    function Get-UnstagedRuntime {
        Get-ChildItem -LiteralPath $sdk -File -Filter '*.dll' | Where-Object {
            $target = Join-Path $out $_.Name
            !(Test-Path -LiteralPath $target) -or (Get-RuntimeHash $target) -ne (Get-RuntimeHash $_.FullName)
        }
    }
    if (Get-UnstagedRuntime) {
        Write-Host 'Asking ca2 to stage the new runtime libraries...'
        $buildArgs[-1] += ';Append'
        Invoke-Checked $msbuild $buildArgs
    }
    $missing = Get-UnstagedRuntime
    if ($missing) { throw "Runtime libraries missing or outdated in $out : $($missing.Name -join ', ')" }
    if (!(Test-Path "$out\_app_simple_drawing.exe")) { throw "Simple Drawing was not built in $out." }
    Write-Host "Ready for F5. Simple Drawing, Debug x64. Solution at $solution"
    if (!$NoOpen) { Start-Process -FilePath $ide -ArgumentList ('"' + $solution + '"') -WindowStyle Normal }
} finally {
    Pop-Location
    foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name,$saved[$name]) }
}
