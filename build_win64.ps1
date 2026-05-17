$ErrorActionPreference = "Stop"

$AsmFile = "main.asm"
$ObjFile = "main.obj"
$ExeFile = "main.exe"

$Nasm = Get-Command nasm -ErrorAction SilentlyContinue
if ($null -eq $Nasm) {
    Write-Host "NASM was not found in PATH."
    Write-Host "Install NASM first, then reopen PowerShell or VS Code."
    exit 1
}

Write-Host "Assembling $AsmFile -> $ObjFile"
& nasm -f win64 $AsmFile -o $ObjFile

$Gcc = Get-Command gcc -ErrorAction SilentlyContinue
if ($null -eq $Gcc) {
    Write-Host ""
    Write-Host "NASM assembly succeeded, but gcc was not found in PATH."
    Write-Host "Install MSYS2 MinGW-w64 UCRT64 GCC, then add C:\msys64\ucrt64\bin to PATH."
    Write-Host "After that, run this script again to link main.exe."
    exit 1
}

Write-Host "Linking $ObjFile -> $ExeFile"
& gcc $ObjFile -o $ExeFile

Write-Host "Build complete: $ExeFile"
