# Provoque 5 pannes sur une COPIE de la base et mesure leur detection.
# La base contoso n'est jamais modifiee. Fermer Power BI avant de lancer.
$copie   = "contoso_pannes"
$mois    = "2025-12-01"
$racine  = Split-Path $PSScriptRoot
$journal = "$racine\logs\pannes.log"
$dec     = "order_date >= '2025-12-01' AND order_date < '2026-01-01'"
$ligne   = "(order_key, line_number) = (SELECT order_key, line_number FROM mart.fact_sales WHERE $dec ORDER BY 1, 2 LIMIT 1)"

function Invoke-Sql($base, $sql) {
    $r = docker exec contoso-pg psql -U postgres -d $base -v ON_ERROR_STOP=1 -qAt -c $sql
    if ($LASTEXITCODE -ne 0) { throw "SQL en echec : $sql" }
    $r
}

$pannes = @(
    @{ Nom = "Aucune (temoin)";   Attendu = 0; Base = $copie
       Casser  = "SELECT 1"
       Reparer = "SELECT 1" },
    @{ Nom = "Base inaccessible"; Attendu = 1; Base = "postgres"
       Casser  = "ALTER DATABASE $copie ALLOW_CONNECTIONS false"
       Reparer = "ALTER DATABASE $copie ALLOW_CONNECTIONS true" },
    @{ Nom = "Colonne renommee";  Attendu = 1; Base = $copie
       Casser  = "ALTER TABLE raw.orderrows RENAME COLUMN net_price TO prix_net"
       Reparer = "ALTER TABLE raw.orderrows RENAME COLUMN prix_net TO net_price" },
    @{ Nom = "Doublons";          Attendu = 1; Base = $copie
       Casser  = "CREATE TABLE raw.sauvegarde AS SELECT r.* FROM raw.orderrows r JOIN raw.orders o USING (order_key) WHERE o.$dec; INSERT INTO raw.orderrows SELECT * FROM raw.sauvegarde"
       Reparer = "DELETE FROM raw.orderrows WHERE order_key IN (SELECT order_key FROM raw.sauvegarde); INSERT INTO raw.orderrows SELECT * FROM raw.sauvegarde; DROP TABLE raw.sauvegarde" },
    @{ Nom = "Fichier vide";      Attendu = 1; Base = $copie
       Casser  = "CREATE TABLE raw.sauvegarde AS SELECT * FROM raw.orders WHERE $dec; DELETE FROM raw.orders WHERE $dec"
       Reparer = "INSERT INTO raw.orders SELECT * FROM raw.sauvegarde; DROP TABLE raw.sauvegarde" },
    @{ Nom = "Prix x 100";        Attendu = 1; Base = $copie
       Casser  = "UPDATE raw.orderrows SET unit_price = unit_price * 100, net_price = net_price * 100 WHERE $ligne; UPDATE raw.sales SET unit_price = unit_price * 100, net_price = net_price * 100 WHERE $ligne"
       Reparer = "UPDATE raw.orderrows SET unit_price = unit_price / 100, net_price = net_price / 100 WHERE $ligne; UPDATE raw.sales SET unit_price = unit_price / 100, net_price = net_price / 100 WHERE $ligne" },
    @{ Nom = "Aucune (fin)";      Attendu = 0; Base = $copie
       Casser  = "SELECT 1"
       Reparer = "SELECT 1" }
)

$ErrorActionPreference = "Stop"
$total = "SELECT count(*) || ' / ' || round(sum(sales_amount), 2) FROM mart.fact_sales"
Invoke-Sql "postgres" "CREATE DATABASE $copie TEMPLATE contoso STRATEGY file_copy"
try {
    $reference = Invoke-Sql $copie $total
    $resultats = foreach ($p in $pannes) {
        Invoke-Sql $p.Base $p.Casser | Out-Null
        $chrono = [Diagnostics.Stopwatch]::StartNew()
        & "$racine\lancer.ps1" -Mois $mois -Base $copie -Journal $journal -SansAlerte *> $null
        $code = $LASTEXITCODE
        $chrono.Stop()
        Invoke-Sql $p.Base $p.Reparer | Out-Null
        [pscustomobject]@{
            Panne    = $p.Nom
            Code     = $code
            Conforme = ($code -eq $p.Attendu)
            Secondes = [math]::Round($chrono.Elapsed.TotalSeconds, 1)
            Donnees  = if ((Invoke-Sql $copie $total) -eq $reference) { "intactes" } else { "MODIFIEES" }
        }
    }
    $resultats | Format-Table -AutoSize
}
finally {
    Invoke-Sql "postgres" "DROP DATABASE IF EXISTS $copie WITH (FORCE)" | Out-Null
}
if (@($resultats | Where-Object { -not $_.Conforme -or $_.Donnees -ne "intactes" }).Count -gt 0) { exit 1 }
exit 0
