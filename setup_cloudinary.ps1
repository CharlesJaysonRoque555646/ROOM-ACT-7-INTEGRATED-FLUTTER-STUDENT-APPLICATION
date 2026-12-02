[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

$flutterCommand = Get-Command flutter.bat -ErrorAction SilentlyContinue
$flutterPath = if ($flutterCommand) {
    $flutterCommand.Source
} else {
    Join-Path $env:USERPROFILE 'develop\flutter\bin\flutter.bat'
}
if (-not (Test-Path -LiteralPath $flutterPath)) {
    throw 'Flutter was not found. Run this script in your VS Code Flutter terminal.'
}

Write-Host 'Preparing the Cloudinary image-upload activity...'
Write-Host 'Cloud Name: vcjlwoxo. Unsigned preset: student_image_upload.'
& $flutterPath pub get
if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed. Check your internet connection.' }

Write-Host 'Opening Chrome. Log in with your registered app email and password.'
Write-Host 'For a new account, click Register inside the app and choose a password of at least 6 characters.'
Write-Host 'Open Dashboard > Upload Image. Choose a JPG or PNG up to 5 MB.'
& $flutterPath run -d chrome
exit $LASTEXITCODE
