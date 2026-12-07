[CmdletBinding(DefaultParameterSetName='Menu')]
param(
    [Parameter(ParameterSetName='Check')]
    [ValidateSet('rapido','aggiornamenti','riavvii','prestazioni','rete','stampante','audio','periferiche','sistema')]
    [string]$Controllo,

    [Parameter(ParameterSetName='Case')]
    [ValidateRange(1,2)]
    [int]$Caso
)

$ErrorActionPreference = 'Stop'
if ([Console]::IsOutputRedirected) { [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) }
$casePath = Join-Path $PSScriptRoot 'Casi demo.json'
$cases = (Get-Content -LiteralPath $casePath -Raw -Encoding UTF8 | ConvertFrom-Json)
$checks = [ordered]@{
    'rapido' = 'Check rapido'
    'aggiornamenti' = 'Windows Update'
    'riavvii' = 'Riavvii improvvisi'
    'prestazioni' = 'PC lento, memoria e disco'
    'rete' = 'Wi-Fi e rete'
    'stampante' = 'Stampante e coda'
    'audio' = 'Audio, microfono e webcam'
    'periferiche' = 'Driver e periferiche'
    'sistema' = 'Identità del PC'
}

function Write-Section([string]$Title) {
    Write-Host ''
    Write-Host $Title -ForegroundColor Cyan
}

function Write-Finding([string]$Level, [string]$Message) {
    $color = switch ($Level) { 'DA VERIFICARE' {'Yellow'} 'NON DISPONIBILE' {'DarkYellow'} default {'Gray'} }
    Write-Host "[$Level] $Message" -ForegroundColor $color
}

function Read-Check([string]$Name, [scriptblock]$Work) {
    try { & $Work }
    catch { Write-Finding 'NON DISPONIBILE' "$Name. $($_.Exception.Message)" }
}

function Show-Identity {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $pc = Get-CimInstance -ClassName Win32_ComputerSystem
    $version = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    Write-Finding 'DATO' "$($env:COMPUTERNAME) · $($pc.Model)"
    Write-Finding 'DATO' "$($os.Caption) $($version.DisplayVersion) · build $($os.BuildNumber).$($version.UBR)"
}

function Show-Disk {
    $disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'"
    if (!$disk -or !$disk.Size) { Write-Finding 'NON DISPONIBILE' 'Spazio del disco di sistema non rilevato.'; return }
    $free = [math]::Round($disk.FreeSpace / 1GB,1)
    $percent = [math]::Round(100 * $disk.FreeSpace / $disk.Size,1)
    if ($percent -le 10 -or $free -lt 10) {
        Write-Finding 'DA VERIFICARE' "$($disk.DeviceID) ha $free GB liberi ($percent%). Cerca Archiviazione da Start e verifica quali categorie occupano spazio."
    } else { Write-Finding 'DATO' "$($disk.DeviceID) ha $free GB liberi ($percent%)." }
}

function Show-Resources {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    if (!$os.TotalVisibleMemorySize) { Write-Finding 'NON DISPONIBILE' 'Memoria non rilevata.'; return }
    $used = [math]::Round(100 * (1 - $os.FreePhysicalMemory / $os.TotalVisibleMemorySize))
    $total = [math]::Round($os.TotalVisibleMemorySize / 1MB,1)
    if ($used -ge 90) {
        Write-Finding 'DA VERIFICARE' "RAM in uso: $used% di $total GB visibili. Apri Gestione attività mentre il PC è lento e ordina per Memoria."
    } else { Write-Finding 'DATO' "RAM in uso: $used% di $total GB visibili." }
}

function Show-PendingRestart {
    $restartKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    )
    $indicators = @($restartKeys | Where-Object { Test-Path -LiteralPath $_ -ErrorAction Stop })
    if ($indicators.Count) {
        Write-Finding 'DA VERIFICARE' "Trovato un indicatore di riavvio: $(($indicators | ForEach-Object { Split-Path $_ -Leaf }) -join ', '). Apri Start → Windows Update e leggi il messaggio."
    } else {
        Write-Finding 'DATO' 'I due indicatori di riavvio non risultano presenti. Apri Start → Windows Update per verificare lo stato.'
    }
}

function Show-Service([string]$Name, [string]$Label) {
    $service = Get-Service -Name $Name
    Write-Finding 'DATO' "$Label ($Name): $($service.Status)."
}

function Show-Restarts {
    try {
        $events = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Power'; Id=41; StartTime=(Get-Date).AddHours(-24)} -MaxEvents 3)
    } catch {
        if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { throw }
        $events = @()
    }
    if (!$events.Count) {
        Write-Finding 'DATO' 'Nessun evento Kernel-Power 41 trovato nelle ultime 24 ore.'
        return
    }
    $events | ForEach-Object {
        Write-Finding 'DA VERIFICARE' "Riavvio anomalo registrato: $($_.TimeCreated.ToString('dd/MM HH:mm')) · Kernel-Power 41. Confronta con lʼora segnalata per cercare la causa."
    }
}

function Show-Network {
    $active = @(Get-NetIPConfiguration -All | Where-Object {
        $_.NetAdapter.Status -eq 'Up' -and ($_.NetAdapter.HardwareInterface -or $_.IPv4DefaultGateway -or $_.IPv6DefaultGateway)
    })
    if (!$active.Count) {
        Write-Finding 'DA VERIFICARE' 'Nessuna scheda fisica attiva o scheda virtuale con gateway rilevata. Controlla le connessioni con ncpa.cpl.'
        return
    }
    foreach ($interface in $active) {
        $ipv4 = @($interface.IPv4Address | ForEach-Object { $_.IPAddress })
        $gateway = @($interface.IPv4DefaultGateway | ForEach-Object { $_.NextHop })
        if ($ipv4 -like '169.254.*') {
            Write-Finding 'DA VERIFICARE' "$($interface.InterfaceAlias) ha un IPv4 169.254.x.x. Verifica collegamento e assegnazione DHCP."
        }
        if ($ipv4.Count -and !$gateway.Count) {
            Write-Finding 'DATO' "$($interface.InterfaceAlias) senza gateway IPv4. Può essere normale su una rete locale isolata."
        }
        if ($gateway.Count -or $interface.IPv6DefaultGateway) {
            Write-Finding 'DATO' "$($interface.InterfaceAlias) attiva con gateway configurato. Per verificare Internet prova il sito che interessa al cliente."
        }
        if (!$ipv4.Count -and !$interface.IPv6DefaultGateway) {
            Write-Finding 'DA VERIFICARE' "$($interface.InterfaceAlias) attiva ma senza IPv4 o gateway IPv6 rilevato. Controlla la configurazione della rete usata."
        }
    }
}

function Show-Printers {
    $spooler = Get-Service -Name Spooler
    if ($spooler.Status -eq 'Stopped') {
        Write-Finding 'DA VERIFICARE' 'Spooler di stampa fermo. Se il cliente deve stampare, verifica prima la causa e la procedura IT.'
    } else { Write-Finding 'DATO' "Spooler di stampa: $($spooler.Status)." }
    $printers = @(Get-CimInstance -ClassName Win32_Printer)
    if (!$printers.Count) { Write-Finding 'DATO' 'Windows non ha restituito stampanti configurate.'; return }
    foreach ($printer in $printers) {
        if ($printer.WorkOffline) { Write-Finding 'DA VERIFICARE' "$($printer.Name): Windows la indica offline. Apri la coda e controlla il collegamento." }
        else { Write-Finding 'DATO' "$($printer.Name) · marcata offline da Windows: no." }
    }
}

function Show-Devices([switch]$AudioVideo) {
    if ($AudioVideo) {
        $devices = @(Get-PnpDevice -PresentOnly -Class AudioEndpoint,Media,Camera,Image)
        if (!$devices.Count) { Write-Finding 'DATO' 'Nessun dispositivo audio o video restituito.' }
    } else {
        $devices = @(Get-PnpDevice -PresentOnly | Where-Object Status -ne 'OK')
        if (!$devices.Count) { Write-Finding 'DATO' 'Nessun dispositivo presente riportato con stato diverso da OK.' }
    }
    foreach ($device in ($devices | Select-Object -First 15)) {
        $name = if ($device.FriendlyName) { $device.FriendlyName } else { $device.Class }
        $level = if ($device.Status -eq 'OK') { 'DATO' } else { 'DA VERIFICARE' }
        Write-Finding $level "$name · stato $($device.Status)."
    }
    if ($devices.Count -gt 15) { Write-Finding 'DATO' "Altre $($devices.Count - 15) voci. Apri Gestione dispositivi per lʼelenco completo." }
}

function Invoke-Check([string]$Key) {
    Write-Section $checks[$Key]
    Write-Host 'Questi risultati riguardano il PC su cui hai aperto il Toolkit.'
    switch ($Key) {
        'rapido' {
            Read-Check 'Identità PC' { Show-Identity }
            Read-Check 'Spazio disco' { Show-Disk }
            Read-Check 'Memoria' { Show-Resources }
            Read-Check 'Aggiornamenti' { Show-PendingRestart }
            Read-Check 'Riavvii recenti' { Show-Restarts }
            Read-Check 'Rete' { Show-Network }
        }
        'aggiornamenti' {
            Read-Check 'Identità PC' { Show-Identity }
            Read-Check 'Spazio disco' { Show-Disk }
            Read-Check 'Riavvio in sospeso' { Show-PendingRestart }
            Read-Check 'Servizio Windows Update' { Show-Service wuauserv 'Servizio Windows Update' }
            Read-Check 'Servizio BITS' { Show-Service BITS 'Servizio trasferimenti' }
            Write-Host 'Un servizio fermo può avviarsi su richiesta. Se Windows Update mostra un errore, leggi codice e KB nella Cronologia aggiornamenti.'
        }
        'riavvii' {
            Read-Check 'Riavvii recenti' { Show-Restarts }
            Read-Check 'Riavvio in sospeso' { Show-PendingRestart }
            Write-Host 'Chiedi a che ora si è riavviato il PC e cerca il giorno in Visualizza cronologia affidabilità.'
        }
        'prestazioni' {
            Read-Check 'Memoria' { Show-Resources }
            Read-Check 'Spazio disco' { Show-Disk }
            Write-Host 'Durante il rallentamento apri Gestione attività → Processi e confronta CPU, Memoria e Disco.'
        }
        'rete' { Read-Check 'Rete' { Show-Network } }
        'stampante' { Read-Check 'Stampanti' { Show-Printers } }
        'audio' {
            Read-Check 'Dispositivi audio e video' { Show-Devices -AudioVideo }
            Write-Host 'Se i dispositivi compaiono, prova ingresso e uscita in Impostazioni → Sistema → Audio.'
        }
        'periferiche' { Read-Check 'Periferiche' { Show-Devices } }
        'sistema' { Read-Check 'Identità PC' { Show-Identity } }
    }
    Write-Host ''
    Write-Host 'DA VERIFICARE indica un indizio da confrontare con il sintomo del cliente.' -ForegroundColor DarkGray
}

function Get-CaseCheck([int]$Number) {
    return ($cases | Where-Object Number -eq $Number | Select-Object -First 1).Check
}

function Show-Case($Item) {
    Write-Section ('{0:00} · {1}' -f $Item.Number,$Item.Title)
    Write-Host "CHIEDI AL CLIENTE  $($Item.Ask)"
    Write-Host ''
    foreach ($step in $Item.Steps) { Write-Host $step }
    Write-Host ''
    Write-Host "SE NON FUNZIONA  $($Item.Alternative)"
    Write-Host "SUL MOMENTO      $($Item.Live)"
    Write-Host "NEL TICKET       $($Item.Ticket)"
}

function Open-CaseMenu {
    $selection = (Read-Host 'Scrivi il numero del caso, una parola del problema o * per tutti. Invio torna al menu').Trim()
    if (!$selection) { return }
    $selectedCases = if ($selection -eq '*') { $cases }
    elseif ($selection -match '^\d{1,2}$') { $cases | Where-Object Number -eq ([int]$selection) }
    else {
        $matching = @($cases | Where-Object { $_.Title -match [regex]::Escape($selection) })
        if (!$matching.Count) { $matching = @($cases | Where-Object { $_.Ask -match [regex]::Escape($selection) }) }
        $matching
    }
    $selectedCases = @($selectedCases | Where-Object { $_ })
    if (!$selectedCases.Count) { Write-Host 'Nessuna scheda trovata. Prova una parola come stampa, rete o riavvio.'; return }
    if ($selectedCases.Count -gt 1) {
        $selectedCases | ForEach-Object { Write-Host ('  {0:00}  {1}' -f $_.Number,$_.Title) }
        $number = (Read-Host 'Numero della scheda. Invio torna al menu').Trim()
        if ($number -notmatch '^\d{1,2}$') { return }
        $item = $selectedCases | Where-Object Number -eq ([int]$number) | Select-Object -First 1
        if (!$item) { return }
    } else { $item = $selectedCases[0] }
    Show-Case $item
    $check = Get-CaseCheck $item.Number
    if ($check -and (Read-Host "Premi C per il controllo su questo PC ($($checks[$check])). Invio torna al menu") -eq 'C') {
        Invoke-Check $check
    }
}

if ($Controllo) { Invoke-Check $Controllo; return }
if ($Caso) { Show-Case ($cases | Where-Object Number -eq $Caso); return }

Write-Host 'TOOLKIT HELP DESK · MATTIA' -ForegroundColor Cyan
Write-Host "Controlli diagnosi Windows e $($cases.Count) schede demo."
do {
    Write-Host ''
    Write-Host '  [1] Fai il check rapido di questo PC'
    Write-Host '  [2] Cerca il problema e vedi cosa dire al cliente'
    Write-Host '  [3] Scegli un controllo su questo PC'
    Write-Host '  [0] Esci'
    $choice = (Read-Host 'Scegli').Trim()
    switch ($choice) {
        '1' { Invoke-Check 'rapido' }
        '2' { Open-CaseMenu }
        '3' {
            $keys = @($checks.Keys | Where-Object { $_ -ne 'rapido' })
            for ($i=0; $i -lt $keys.Count; $i++) { Write-Host ('  [{0}] {1}' -f ($i+1),$checks[$keys[$i]]) }
            $number = (Read-Host 'Numero del controllo. Invio torna al menu').Trim()
            if ($number -match '^[1-8]$') { Invoke-Check $keys[([int]$number)-1] }
        }
    }
} until ($choice -eq '0')


