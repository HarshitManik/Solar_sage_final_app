$cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject "CN=SolarSageAI Developer" -CertStoreLocation Cert:\CurrentUser\My
$pwd = ConvertTo-SecureString -String "SolarSage2025!" -Force -AsPlainText
Export-PfxCertificate -Cert $cert -FilePath .\tools\dev-cert.pfx -Password $pwd
Write-Host "PFX saved to tools/dev-cert.pfx"