# ==============================================================================
# SCRIPT MAESTRO DE DESPLIEGUE AUTOMATIZADO - SOPORTE TI (WINDOWS 11 26H2)
# ==============================================================================

$ErrorActionPreference = "SilentlyContinue"
Start-Transcript -Path "C:\Windows\Temp\DespliegueTI.log" -Append

# 0. PARTICIONADO DE DISCO: C: EN 250GB Y D: CON EL ESPACIO RESTANTE
Write-Host "[1/7] Configurando particiones C: (250GB) y D: (Datos)..." -ForegroundColor Yellow

$ParticionC = Get-Partition -DriveLetter C
$Tamano250GB = 250GB

# Verificar que la unidad C: sea mayor a 260GB antes de recortar (evita errores en discos pequeños)
if ($ParticionC.Size -gt 260GB) {
    Resize-Partition -DriveLetter C -Size $Tamano250GB
    New-Partition -DiskNumber $ParticionC.DiskNumber -UseMaximumSize -DriveLetter D | Format-Volume -FileSystem NTFS -NewFileSystemLabel "Datos" -Confirm:$false
    Write-Host " -> Unidad C: ajustada a 250GB y unidad D: (Datos) creada correctamente." -ForegroundColor Green
} else {
    Write-Host " -> El disco es menor o igual a 260GB; se omite la creacion de la unidad D:." -ForegroundColor Gray
}

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host " INICIANDO CONFIGURACION AUTOMATICA EN LA NUBE (TI)" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# 1. AJUSTES ESPECIFICOS PARA WINDOWS 11 26H2
Write-Host "[2/7] Aplicando optimizaciones para Windows 11 26H2..." -ForegroundColor Yellow

# Forzar el registro inmediato de winget (DesktopAppInstaller) en primer inicio
Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe

# Desactivar Windows Settings Backup automatico para evitar sincronizacion no deseada
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\SettingSync" /v DisableSettingSync /t REG_DWORD /d 2 /f

# 2. OPTIMIZACIONES GENERALES
Write-Host "[3/7] Configurando preferencias del sistema..." -ForegroundColor Yellow

# Activar bloqueo numerico (NumLock) por defecto al arrancar
Set-ItemProperty -Path 'HKU:\.DEFAULT\Control Panel\Keyboard' -Name "InitialKeyboardIndicators" -Value "2"

# Activar caracteristica .NET Framework 3.5 (incluye .NET 2.0 y 3.0)
Write-Host "[4/7]  Habilitando .NET Framework 3.5..." -ForegroundColor Green
Enable-WindowsOptionalFeature -Online -FeatureName "NetFx3" -All -NoRestart
# 3. LIMPIEZA DE BLOATWARE (APLICACIONES INNECESARIAS DE FABRICA)
Write-Host "[5/7] Eliminando aplicaciones preinstaladas innecesarias..." -ForegroundColor Yellow

$Bloatware = @(
    "Microsoft.BingNews",
    "Microsoft.BingWeather",
    "Microsoft.GamingApp",
    "Microsoft.GetHelp",
    "Microsoft.Getstarted",
    "Microsoft.MicrosoftOfficeHub",
    "Microsoft.MicrosoftSolitaireCollection",
    "Microsoft.People",
    "Microsoft.PowerAutomateDesktop",
    "Microsoft.Todos",
    "Microsoft.WindowsFeedbackHub",
    "Microsoft.Xbox.TCUI",
    "Microsoft.XboxGameOverlay",
    "Microsoft.XboxGamingOverlay",
    "Microsoft.XboxIdentityProvider",
    "Microsoft.XboxSpeechToTextOverlay",
    "Microsoft.YourPhone",
    "Microsoft.ZuneMusic",
    "Microsoft.ZuneVideo",
    "Clipchamp.Clipchamp"
)

foreach ($App in $Bloatware) {
    Get-AppxPackage -Name $App -AllUsers | Remove-AppxPackage -AllUsers
    Get-AppxProvisionedPackage -Online | Where-Object DisplayName -Like $App | Remove-AppxProvisionedPackage -Online
}

# 4. INSTALACION SILENCIOSA DE SOFTWARE BASE CON WINGET
Write-Host "[6/7] Instalando aplicaciones corporativas estandar..." -ForegroundColor Yellow

# Actualizar fuentes de winget aceptando acuerdos automaticamente
winget source update --disable-interactivity

$AppsConIdioma = @(
    @{ Id = "Google.Chrome"; Lang = "es" },
    @{ Id = "Mozilla.Firefox"; Lang = "es-ES" },
    @{ Id = "Adobe.Acrobat.Reader.64-bit"; Lang = "es-ES" },
    @{ Id = "7zip.7zip"; Lang = "" },
    @{ Id = "Microsoft.Office"; Lang = "es-ES" }
    @{ Id = "9WZDNCRFJBH4"; Lang = "" }
)

foreach ($Item in $AppsConIdioma) {
    $argsList = @("install", "--id", $Item.Id, "--exact", "--silent", "--accept-package-agreements", "--accept-source-agreements", "--disable-interactivity")
    if ($Item.Lang) { $argsList += @("--locale", $Item.Lang) }
    & winget @argsList
}

# 5. PARCHE DE SEGURIDAD ACUMULATIVO DE DICIEMBRE 2026 (WINDOWS 11 26H2)
Write-Host "[7/7] Instalando parche acumulativo especifico (KB5143579 / KB5135566)..." -ForegroundColor Yellow

# Instalar modulo PSWindowsUpdate sin pedir confirmacion
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force
Install-Module -Name PSWindowsUpdate -Force -Confirm:$false
Import-Module PSWindowsUpdate

# Buscar e instalar unicamente los KB exactos de diciembre 2026 sin reiniciar abruptamente
Get-WindowsUpdate -KBArticleID "KB5143579","KB5135566" -AcceptAll -Install -IgnoreReboot

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host " CONFIGURACION FINALIZADA. REINICIA EL EQUIPO." -ForegroundColor Cyan
Write-Host " Log guardado en: C:\Windows\Temp\DespliegueTI.log" -ForegroundColor Gray
Write-Host "=====================================================" -ForegroundColor Cyan

Stop-Transcript
