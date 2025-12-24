# MSIX Installation Guide

## Prerequisites
- Windows 10/11
- Developer Mode enabled (Settings > Update & Security > For developers)
- "Install apps from any source" enabled

## Installation Steps
1. Double-click the .msix package
2. When prompted about the developer certificate, click "Install Certificate"
3. Select "Local Machine" and click Next
4. Select "Place all certificates in the following store" and click "Browse"
5. Select "Trusted Root Certification Authorities" and click OK
6. Click Next and then Finish
7. Click Yes on the UAC prompt
8. Return to the MSIX installer and click Install

## Running the App
- Launch "SolarSage AI" from the Start Menu
- First run may trigger Windows Defender - approve the network access

## Troubleshooting
If you encounter issues:
1. Check Windows Event Viewer for app errors
2. Logs are in %LOCALAPPDATA%\SolarSageAI
3. For network errors, check firewall settings
4. For backend issues, restart the application