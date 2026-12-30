param(
    [Parameter(Mandatory)][ValidatePattern('^\d{4}-(0[1-9]|1[0-2])-01$')][string]$Mois,   # premier jour du mois
    [string]$Base = "contoso",
    [string]$Journal,
    [switch]$SansAlerte
)

if (-not $Journal) { $Journal = "$PSScriptRoot\logs\pipeline.log" }
$ErrorActionPreference = "Continue"   # psql envoie aussi ses simples messages sur la sortie d'erreur
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
New-Item -ItemType Directory -Force (Split-Path $Journal) | Out-Null
$debut = Get-Date

function Write-Journal($texte) {
    $ligne = "{0:yyyy-MM-dd HH:mm:ss} | {1} | {2}" -f (Get-Date), $Mois, $texte
    Write-Host $ligne
    Add-Content -Path $Journal -Value $ligne -Encoding UTF8
}

function Invoke-Commande($nom, [scriptblock]$commande) {
    $sortie = & $commande 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $sortie | ForEach-Object { Write-Host $_ }
    if ($code -ne 0) {
        $cause = $sortie | Where-Object { $_ -match 'error|fatal|cannot|failed' } | Select-Object -First 1
        Write-Journal "ECHEC | $nom | $cause"
        if (-not $SansAlerte) {
            (New-Object -ComObject WScript.Shell).Popup("Echec : $nom, mois $Mois.`n$cause`n`nNe pas actualiser Power BI.", 30, "Pipeline ventes", 16) | Out-Null
        }
        exit 1
    }
}

Invoke-Commande "Copie des scripts" { docker cp "$PSScriptRoot\sql\05_tests.sql" contoso-pg:/tmp/05_tests.sql }
Invoke-Commande "Copie des scripts" { docker cp "$PSScriptRoot\sql\06_chargement.sql" contoso-pg:/tmp/06_chargement.sql }
Invoke-Commande "Chargement et tests" { docker exec contoso-pg psql -U postgres -d $Base -v ON_ERROR_STOP=1 -v "mois=$Mois" -f /tmp/06_chargement.sql }

$duree = [math]::Round(((Get-Date) - $debut).TotalSeconds)
Write-Journal "SUCCES | $duree s"
exit 0
