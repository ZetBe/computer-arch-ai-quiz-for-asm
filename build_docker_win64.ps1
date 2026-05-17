$ErrorActionPreference = "Stop"

$ImageName = "computer-arch-asm-win64-builder"
$ProjectRoot = (Resolve-Path ".").Path
$DockerProjectRoot = $ProjectRoot -replace "\\", "/"

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)]
        [scriptblock]$Command,
        [Parameter(Mandatory = $true)]
        [string]$FailureMessage
    )

    & $Command
    if ($LASTEXITCODE -ne 0) {
        Write-Host $FailureMessage
        exit $LASTEXITCODE
    }
}

$Docker = Get-Command docker -ErrorAction SilentlyContinue
if ($null -eq $Docker) {
    Write-Host "Docker was not found in PATH."
    Write-Host "Install Docker Desktop, then reopen PowerShell or VS Code."
    exit 1
}

Write-Host "Building Docker image: $ImageName"
Invoke-CheckedCommand `
    -Command { docker build -f Dockerfile.win64 -t $ImageName . } `
    -FailureMessage "Docker image build failed. Check whether Docker Desktop is running."

Write-Host "Building Windows x64 executable inside Docker"
Invoke-CheckedCommand `
    -Command {
        docker run --rm `
            -v "${DockerProjectRoot}:/work" `
            -w /work `
            $ImageName `
            bash -lc "nasm -f win64 main.asm -o main.obj && x86_64-w64-mingw32-gcc main.obj -o main.exe -static"
    } `
    -FailureMessage "Docker build command failed. main.exe was not rebuilt."

Write-Host "Build complete: main.exe"
