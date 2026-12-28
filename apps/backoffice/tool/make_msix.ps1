# Packs `flutter build windows --release` as an MSIX. Without -CertificateThumbprint it signs with a new test
# certificate, whose public part (sapa-test.cer) has to be trusted on the computer that installs the package.
param(
  [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
  [string]$Publisher = 'CN=Sapa Test',
  [string]$CertificateThumbprint
)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
  $release = 'build\windows\x64\runner\Release'
  if (-not (Test-Path "$release\backoffice.exe")) { throw 'Build first: flutter build windows --release' }
  $layout = 'build\windows\msix'
  $package = 'build\windows\sapa-backoffice.msix'
  foreach ($old in $layout, $package) { if (Test-Path $old) { Remove-Item $old -Recurse -Force } }

  Copy-Item $release $layout -Recurse
  Copy-Item windows\packaging\Assets "$layout\Assets" -Recurse
  # The fourth number of an MSIX version is reserved, so it is always 0.
  (Get-Content windows\packaging\AppxManifest.xml -Raw -Encoding utf8).Replace('$(Version)', "$Version.0").Replace('$(Publisher)', $Publisher) |
    Set-Content "$layout\AppxManifest.xml" -Encoding utf8

  $kit = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\10.*\x64\makeappx.exe' |
    Sort-Object { [version]$_.Directory.Parent.Name } | Select-Object -Last 1 | Split-Path
  & "$kit\makeappx.exe" pack /o /d $layout /p $package
  if ($LASTEXITCODE) { throw 'makeappx failed' }

  if (-not $CertificateThumbprint) {
    $certificate = New-SelfSignedCertificate -Type Custom -Subject $Publisher -KeyUsage DigitalSignature `
      -FriendlyName 'Sapa test signing' -CertStoreLocation Cert:\CurrentUser\My `
      -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
    $CertificateThumbprint = $certificate.Thumbprint
    Export-Certificate -Cert $certificate -FilePath build\windows\sapa-test.cer | Out-Null
  }
  & "$kit\signtool.exe" sign /fd SHA256 /sha1 $CertificateThumbprint /s My $package
  if ($LASTEXITCODE) { throw 'signtool failed' }
  Write-Output "Packaged $package ($Version.0, $Publisher)"
} finally {
  Pop-Location
}
