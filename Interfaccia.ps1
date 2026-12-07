param([switch]$Verifica)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Security\Microsoft.PowerShell.Security.psd1')
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$cases = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'Casi demo.json') | ConvertFrom-Json
$resources = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'Risorse del toolkit.json') | ConvertFrom-Json
$commandById = @{}
foreach ($command in $resources.Commands) { $commandById[$command.Id] = $command }

$ink = [Drawing.ColorTranslator]::FromHtml('#172638')
$muted = [Drawing.ColorTranslator]::FromHtml('#4B5F71')
$navy = [Drawing.ColorTranslator]::FromHtml('#112947')
$accent = [Drawing.ColorTranslator]::FromHtml('#0B675A')
$paper = [Drawing.Color]::White
$background = [Drawing.ColorTranslator]::FromHtml('#EEF3F6')
$bodyFont = New-Object Drawing.Font('Segoe UI', 10)
$boldFont = New-Object Drawing.Font($bodyFont, [Drawing.FontStyle]::Bold)

$window = New-Object Windows.Forms.Form
$window.Text = 'Toolkit Help Desk | Mattia Magaletti'
$window.ClientSize = New-Object Drawing.Size(1170, 720)
$window.MinimumSize = New-Object Drawing.Size(850, 595)
$window.StartPosition = 'CenterScreen'
$window.AutoScaleMode = 'Dpi'
$window.Font = $bodyFont
$window.BackColor = $background

function New-Label([string]$Text, [float]$Size=10, [bool]$Bold=$false) {
    $label = New-Object Windows.Forms.Label
    $label.Text = $Text
    $label.Dock = 'Fill'
    $label.TextAlign = 'MiddleLeft'
    $label.ForeColor = $ink
    $fontStyle = if ($Bold) { 'Bold' } else { 'Regular' }
    $label.Font = [Drawing.Font]::new('Segoe UI', $Size, [Drawing.FontStyle]$fontStyle)
    return $label
}

function New-Grid([int]$Columns, [int]$Rows) {
    $grid = New-Object Windows.Forms.TableLayoutPanel
    $grid.Dock = 'Fill'
    $grid.ColumnCount = $Columns
    $grid.RowCount = $Rows
    $grid.Margin = New-Object Windows.Forms.Padding(0)
    return $grid
}

function Add-Row($Grid, [string]$Type, [float]$Size) {
    [void]$Grid.RowStyles.Add((New-Object Windows.Forms.RowStyle($Type, $Size)))
}
function Add-Column($Grid, [float]$Percent) {
    [void]$Grid.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Percent', $Percent)))
}

function New-Button([string]$Text, [bool]$Primary=$false) {
    $button = New-Object Windows.Forms.Button
    $button.Text = $Text
    $button.AutoSize = $true
    $button.Height = 33
    $button.Padding = New-Object Windows.Forms.Padding(10,2,10,2)
    $button.FlatStyle = 'Flat'
    $button.BackColor = if ($Primary) { $accent } else { $paper }
    $button.ForeColor = if ($Primary) { $paper } else { $ink }
    return $button
}

function New-List {
    $list = New-Object Windows.Forms.ListBox
    $list.Dock = 'Fill'
    $list.IntegralHeight = $false
    $list.HorizontalScrollbar = $true
    $list.BorderStyle = 'FixedSingle'
    return $list
}

function New-Detail {
    $box = New-Object Windows.Forms.RichTextBox
    $box.Dock = 'Fill'
    $box.ReadOnly = $true
    $box.DetectUrls = $false
    $box.BorderStyle = 'FixedSingle'
    $box.BackColor = $paper
    $box.ForeColor = $ink
    return $box
}

function New-Actions {
    $row = New-Object Windows.Forms.FlowLayoutPanel
    $row.Dock = 'Fill'
    $row.WrapContents = $true
    return $row
}

function Add-Detail($Box, [string]$Heading, [string]$Text) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $Box.SelectionStart = $Box.TextLength
    if ($Box.TextLength) { $Box.AppendText("`r`n") }
    $Box.SelectionFont = $boldFont
    $Box.SelectionColor = $accent
    $Box.AppendText("$Heading`r`n")
    $Box.SelectionFont = $bodyFont
    $Box.SelectionColor = $ink
    $Box.AppendText("$Text`r`n")
}

function Reset-Scroll($Box) {
    $Box.SelectionStart = 0
    $Box.SelectionLength = 0
    $Box.ScrollToCaret()
}

function Alert([string]$Text) {
    [void][Windows.Forms.MessageBox]::Show($window, $Text, 'Toolkit Help Desk', 'OK', 'Information')
}

function Copy-Text([string]$Text) {
    if (!$Text.Trim()) { return }
    try { [Windows.Forms.Clipboard]::SetText($Text); $status.Text = 'Testo copiato.' }
    catch { Alert 'Gli appunti sono occupati. Riprova tra un momento.' }
}

$root = New-Grid 1 3
Add-Column $root 100
Add-Row $root Absolute 86
Add-Row $root Percent 100
Add-Row $root Absolute 30
$window.Controls.Add($root)
$header = New-Grid 1 2
$header.BackColor = $navy
$header.Padding = New-Object Windows.Forms.Padding(23,12,20,7)
Add-Column $header 100
Add-Row $header Absolute 37
Add-Row $header Percent 100
$title = New-Label 'Toolkit Help Desk' 23 $true
$title.ForeColor = $paper
$tagline = New-Label 'Mattia Magaletti   /   ITC HELP DESK ED11'
$tagline.ForeColor = [Drawing.ColorTranslator]::FromHtml('#E0EBF6')
$header.Controls.Add($title,0,0)
$header.Controls.Add($tagline,0,1)
$root.Controls.Add($header,0,0)

$tabs = New-Object Windows.Forms.TabControl
$tabs.Dock = 'Fill'
$tabs.Margin = New-Object Windows.Forms.Padding(15,10,15,2)
$tabs.Padding = New-Object Drawing.Point(15,5)
$root.Controls.Add($tabs,0,1)
$status = New-Label 'In chiamata usa le schede. I controlli leggono il PC su cui apri il Toolkit.' 9
$status.Padding = New-Object Windows.Forms.Padding(16,0,5,0)
$status.ForeColor = $muted
$root.Controls.Add($status,0,2)

function New-Page([string]$Title) {
    $tab = New-Object Windows.Forms.TabPage($Title)
    $tab.BackColor = $background
    $tab.Padding = New-Object Windows.Forms.Padding(10)
    $tabs.TabPages.Add($tab)
    return $tab
}

function Normalize-Search([string]$Value) {
    $letters = $Value.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    $letters = [regex]::Replace($letters, '\p{Mn}', '')
    return ([regex]::Replace($letters,'[^a-z0-9]+',' ')).Trim()
}

function Find-Cases([string]$Query, [string]$Category) {
    $pool = @($cases | Where-Object { $Category -eq 'Tutte le categorie' -or $_.Category -eq $Category })
    if (!$Query.Trim()) { return $pool }
    if ($Query.Trim() -match '^\d{1,2}$') { return @($pool | Where-Object Number -eq ([int]$Query.Trim())) }
    $clean = Normalize-Search $Query
    $ignored = @('il','lo','la','i','le','un','una','non','ho','va','sul','mi','si','problema','con','che','del','di','da','per','pc')
    $tokens = @($clean -split ' ' | Where-Object { $_.Length -ge 2 -and $_ -notin $ignored })
    if (!$tokens.Count) { return @() }
    $ranked = foreach ($item in $pool) {
        $name = Normalize-Search $item.Title
        $keywords = Normalize-Search "$($item.Words) $($item.Ask)"
        $score = 0
        foreach ($token in $tokens) {
            $safe = [regex]::Escape(($token -replace "^aggiornament[oi]$","aggiornament"))
            if ($name -match "\b$safe") { $score += 4 }
            elseif ($keywords -match "\b$safe") { $score += 1 }
        }
        if ($tokens.Count -gt 1 -and $keywords.Contains($clean)) { $score += 3 }
        if ($score) { [pscustomobject]@{ Item=$item; Score=$score } }
    }
    return @($ranked | Sort-Object @{Expression='Score';Descending=$true}, @{Expression={$_.Item.Number}} | ForEach-Object Item)
}
$toolsNative = @{
    identity=@('msinfo32.exe',''); winver=@('winver.exe',''); taskmgr=@('taskmgr.exe','')
    resmon=@('resmon.exe',''); perfmon=@('perfmon.exe',''); reliability=@('perfmon.exe','/rel')
    events=@('mmc.exe','eventvwr.msc'); dev=@('mmc.exe','devmgmt.msc'); svc=@('mmc.exe','services.msc')
    disk=@('mmc.exe','diskmgmt.msc'); mmsys=@('control.exe','mmsys.cpl'); clean=@('cleanmgr.exe','')
    network=@('control.exe','ncpa.cpl'); controlprinters=@('control.exe','printers')
    rdp=@('mstsc.exe',''); apps=@('control.exe','appwiz.cpl'); firewall=@('control.exe','firewall.cpl')
    dxdiag=@('dxdiag.exe',''); project=@('DisplaySwitch.exe',''); osk=@('osk.exe','')
    cmd=@('cmd.exe',''); explore=@('explorer.exe','')
}
$toolsExternal = @{
    procexp=@('ProcessExplorer','procexp','https://learn.microsoft.com/en-us/sysinternals/downloads/process-explorer')
    tcpview=@('TCPView','tcpview','https://learn.microsoft.com/it-it/sysinternals/downloads/tcpview')
    autoruns=@('Autoruns','Autoruns','https://learn.microsoft.com/en-us/sysinternals/downloads/autoruns')
    vmmap=@('VMMap','vmmap','https://learn.microsoft.com/it-it/sysinternals/downloads/vmmap')
    virtualbox=@('VirtualBox','VirtualBox','https://www.virtualbox.org/')
}
$winSystem = Join-Path $env:SystemRoot 'System32'
$downloadRoot = Join-Path $env:USERPROFILE 'Downloads'
try {
    $folderKey = Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
    $knownDownloads = $folderKey.'{374DE290-123F-4565-9164-39C4925E467B}'
    if ($knownDownloads) { $downloadRoot = [Environment]::ExpandEnvironmentVariables($knownDownloads) }
} catch { }

function Find-External([string]$Id) {
    $folder, $base, $url = $toolsExternal[$Id]
    if ($Id -eq 'virtualbox') {
        $candidates = @()
        if ($env:VBOX_MSI_INSTALL_PATH) { $candidates += Join-Path $env:VBOX_MSI_INSTALL_PATH 'VirtualBox.exe' }
        if ($env:ProgramFiles) { $candidates += Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VirtualBox.exe' }
        return $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    }
    $suffix = switch ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()) {
        'Arm64' { '64a' }; 'X64' { '64' }; default { '' }
    }
    $filename = "$base$suffix.exe"
    foreach ($baseFolder in (Join-Path $PSScriptRoot 'Strumenti'), $downloadRoot) {
        foreach ($candidate in (Join-Path $baseFolder "$folder\$filename"), (Join-Path $baseFolder $filename)) {
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
        }
    }
}

function Open-Tool($Tool) {
    if (!$Tool) { return }
    try {
        if ($toolsExternal.ContainsKey($Tool.Id)) {
            $path = Find-External $Tool.Id
            if (!$path) { Alert 'Programma assente. Usa Pagina ufficiale per trovare il download.'; return }
            $publisher = if ($Tool.Id -eq 'virtualbox') { 'Oracle' } else { 'Microsoft Corporation' }
            $signature = Get-AuthenticodeSignature -LiteralPath $path
            if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch $publisher) {
                Alert 'Firma del programma non verificata. Consulta la pagina ufficiale.'; return
            }
            Start-Process -FilePath $path -WorkingDirectory (Split-Path $path -Parent)
        } elseif ($toolsNative.ContainsKey($Tool.Id)) {
            $exe, $arg = $toolsNative[$Tool.Id]
            $argsToUse = @{FilePath=(Join-Path $winSystem $exe); WorkingDirectory=$winSystem}
            if ($arg) { $argsToUse.ArgumentList = $arg }
            Start-Process @argsToUse
        } elseif ($Tool.Action -eq 'Windows' -and $Tool.Command -match '^(ms-settings:[a-z-]+|windowsdefender:)$') {
            Start-Process -FilePath $Tool.Command
        } else { return }
        $status.Text = "Aperto: $($Tool.Name)."
    } catch { Alert "Non riesco ad aprire $($Tool.Name). $($_.Exception.Message)" }
}

function Can-Open($Tool) {
    return $Tool -and $Tool.Action -in 'Windows','Microsoft','Oracle'
}


function Show-Ticket($CaseItem, [string]$Notes = '') {
    $dialog = New-Object Windows.Forms.Form
    $dialog.Text = 'Bozza ticket'
    $dialog.Font = $bodyFont
    $dialog.StartPosition = 'CenterParent'
    $dialog.ClientSize = New-Object Drawing.Size(640,465)
    $layout = New-Grid 1 3
    Add-Column $layout 100
    Add-Row $layout Absolute 34
    Add-Row $layout Percent 100
    Add-Row $layout Absolute 50
    $layout.Padding = New-Object Windows.Forms.Padding(12)
    $dialog.Controls.Add($layout)
    $layout.Controls.Add((New-Label 'Compila le voci e copia il testo nel sistema autorizzato.'),0,0)
    $ticket = New-Object Windows.Forms.TextBox
    $ticket.Multiline = $true
    $ticket.ScrollBars = 'Vertical'
    $ticket.Dock = 'Fill'
    $ticket.Text = @(
        "Oggetto: $($CaseItem.Title)"
        'Orario e impatto: '
        'Sintomo confermato: '
        'Ipotesi da verificare: '
        'Controlli e risultati:'
        $Notes
        'Soluzione o alternativa: '
        'Esito: risolto / in osservazione / escalation'
        'Team assegnatario e prossimo aggiornamento: '
        ''
        "Da raccogliere per questo caso: $($CaseItem.Ticket)"
    ) -join "`r`n"
    $layout.Controls.Add($ticket,0,1)
    $row = New-Actions
    $copyTicket = New-Button 'Copia bozza' $true
    $closeTicket = New-Button 'Chiudi'
    $closeTicket.DialogResult = 'Cancel'
    $dialog.CancelButton = $closeTicket
    $copyTicket.Tag = $ticket
    $copyTicket.Add_Click({ param($sender,$eventArgs) Copy-Text $sender.Tag.Text })
    $row.Controls.Add($copyTicket)
    $row.Controls.Add($closeTicket)
    $layout.Controls.Add($row,0,2)
    [void]$dialog.ShowDialog($window)
    $dialog.Dispose()
}

$pageCall = New-Page 'In chiamata'
$call = New-Grid 1 5
Add-Column $call 100
Add-Row $call Absolute 32
Add-Row $call Absolute 41
Add-Row $call Absolute 27
Add-Row $call Percent 100
Add-Row $call Absolute 51
$pageCall.Controls.Add($call)
$call.Controls.Add((New-Label 'Che problema ha il cliente?' 14 $true),0,0)
$filters = New-Grid 2 1
Add-Column $filters 67
Add-Column $filters 33
$search = New-Object Windows.Forms.TextBox
$search.Dock = 'Fill'
$search.AccessibleName = 'Cerca il sintomo, per esempio non stampa o PC lento'
$categories = New-Object Windows.Forms.ComboBox
$categories.DropDownStyle = 'DropDownList'
$categories.Dock = 'Fill'
$categories.AccessibleName = 'Categoria delle casistiche'
[void]$categories.Items.Add('Tutte le categorie')
$cases.Category | Sort-Object -Unique | ForEach-Object { [void]$categories.Items.Add($_) }
$categories.SelectedIndex = 0
$filters.Controls.Add($search,0,0)
$filters.Controls.Add($categories,1,0)
$call.Controls.Add($filters,0,1)
$countLabel = New-Label ''
$countLabel.ForeColor = $muted
$call.Controls.Add($countLabel,0,2)
$caseContent = New-Grid 2 1
Add-Column $caseContent 36
Add-Column $caseContent 64
$caseList = New-List
$caseList.AccessibleName = 'Risultati casistiche'
$caseView = New-Detail
$caseView.AccessibleName = 'Procedura per il cliente'
$caseContent.Controls.Add($caseList,0,0)
$caseContent.Controls.Add($caseView,1,0)
$call.Controls.Add($caseContent,0,3)
$caseActions = New-Actions
$caseGuide = New-Button 'Avvia percorso guidato' $true
$caseCommands = New-Button 'Comandi di questa scheda'
$caseTicket = New-Button 'Prepara ticket'
$caseCheck = New-Button 'Apri controlli sul PC'
$caseActions.Controls.Add($caseGuide)
$caseActions.Controls.Add($caseCommands)
$caseActions.Controls.Add($caseTicket)
$caseActions.Controls.Add($caseCheck)
$call.Controls.Add($caseActions,0,4)

$pageGuide = New-Page 'Percorso guidato'
$pageChecks = New-Page 'Controlli sul PC'
$checkGrid = New-Grid 1 7
Add-Column $checkGrid 100
Add-Row $checkGrid Absolute 35
Add-Row $checkGrid Absolute 40
Add-Row $checkGrid Absolute 28
Add-Row $checkGrid Absolute 41
Add-Row $checkGrid Absolute 48
Add-Row $checkGrid Percent 100
Add-Row $checkGrid Absolute 44
$pageChecks.Controls.Add($checkGrid)
$checkGrid.Controls.Add((New-Label 'Scegli cosa controllare sulla macchina aperta' 14 $true),0,0)
$checkRow = New-Grid 2 1
Add-Column $checkRow 65
Add-Column $checkRow 35
$checkCombo = New-Object Windows.Forms.ComboBox
$checkCombo.DropDownStyle = 'DropDownList'
$checkCombo.Dock = 'Fill'
$checkList = [ordered]@{
    rapido='Check rapido di questo PC'; aggiornamenti='Windows Update'; riavvii='Riavvii improvvisi'
    prestazioni='PC lento, memoria e disco'; rete='Wi-Fi e rete'; stampante='Stampanti e coda'
    audio='Audio, microfono e webcam'; periferiche='Driver e periferiche'; sistema='Identità del PC'
}
$checkKeys = @($checkList.Keys)
$checkList.Values | ForEach-Object { [void]$checkCombo.Items.Add($_) }
$checkCombo.SelectedIndex = 0
$runCheck = New-Button 'Avvia diagnosi guidata'
$checkRow.Controls.Add($checkCombo,0,0)
$checkRow.Controls.Add($runCheck,1,0)
$checkGrid.Controls.Add($checkRow,0,1)
$cmdHeading = New-Label 'Comandi CMD per il controllo scelto' 11 $true
$checkGrid.Controls.Add($cmdHeading,0,2)
$cmdRow = New-Grid 2 1
Add-Column $cmdRow 65
Add-Column $cmdRow 35
$checkCmdCombo = New-Object Windows.Forms.ComboBox
$checkCmdCombo.DropDownStyle = 'DropDownList'
$checkCmdCombo.Dock = 'Fill'
$checkCmdCombo.AccessibleName = 'Scegli un comando di controllo CMD'
$runCheckCmd = New-Button 'Esegui comando CMD' $true
$cmdRow.Controls.Add($checkCmdCombo,0,0)
$cmdRow.Controls.Add($runCheckCmd,1,0)
$checkGrid.Controls.Add($cmdRow,0,3)
$cmdPurpose = New-Label '' 9
$cmdPurpose.ForeColor = $muted
$checkGrid.Controls.Add($cmdPurpose,0,4)
$checkView = New-Detail
$checkView.Text = 'Il risultato apparirà qui. I controlli leggono i dati del PC su cui è aperto il Toolkit.'
$checkGrid.Controls.Add($checkView,0,5)
$resultRow = New-Actions
$copyCheck = New-Button 'Copia risultato'
$resetCheckCase = New-Button 'Comandi della categoria'
$resultRow.Controls.Add($copyCheck)
$resultRow.Controls.Add($resetCheckCase)
$checkGrid.Controls.Add($resultRow,0,6)
$copyCheck.Add_Click({ Copy-Text $checkView.Text })

$pageCommands = New-Page 'Comandi e strumenti'
$commandGrid = New-Grid 1 5
Add-Column $commandGrid 100
Add-Row $commandGrid Absolute 32
Add-Row $commandGrid Absolute 37
Add-Row $commandGrid Percent 100
Add-Row $commandGrid Absolute 51
Add-Row $commandGrid Absolute 32
$pageCommands.Controls.Add($commandGrid)
$commandTitle = New-Label 'Libreria dei comandi e delle app' 14 $true
$commandGrid.Controls.Add($commandTitle,0,0)
$commandFilter = New-Grid 2 1
Add-Column $commandFilter 69
Add-Column $commandFilter 31
$commandSearch = New-Object Windows.Forms.TextBox
$commandSearch.Dock = 'Fill'
$commandSearch.AccessibleName = 'Cerca nome o sintassi del comando'
$allCommands = New-Button 'Mostra tutta la libreria'
$commandFilter.Controls.Add($commandSearch,0,0)
$commandFilter.Controls.Add($allCommands,1,0)
$commandGrid.Controls.Add($commandFilter,0,1)
$commandContent = New-Grid 2 1
Add-Column $commandContent 38
Add-Column $commandContent 62
$commandList = New-List
$commandView = New-Detail
$commandContent.Controls.Add($commandList,0,0)
$commandContent.Controls.Add($commandView,1,0)
$commandGrid.Controls.Add($commandContent,0,2)
$toolActions = New-Actions
$toolOpen = New-Button 'Apri strumento' $true
$toolRun = New-Button 'Esegui lettura' $true
$toolCopy = New-Button 'Copia comando'
$toolLink = New-Button 'Pagina ufficiale'
$toolActions.Controls.AddRange(@($toolOpen,$toolRun,$toolCopy,$toolLink))
$commandGrid.Controls.Add($toolActions,0,3)
$commandHelp = New-Label 'I comandi con segnaposto e quelli da concordare con IT si consultano o si copiano.' 9
$commandHelp.ForeColor = $muted
$commandGrid.Controls.Add($commandHelp,0,4)

$script:workItem = $null
$busyTimer = New-Object Windows.Forms.Timer
$busyTimer.Interval = 180
$busyTimer.Add_Tick({
    $item = $script:workItem
    if (!$item -or !$item.Process.HasExited -or !$item.Output.IsCompleted -or !$item.Error.IsCompleted) { return }
    $busyTimer.Stop()
    try {
        $output = $item.Output.Result.Trim()
        $errors = $item.Error.Result.Trim()
        $view = $item.View
        $view.Clear()
        Add-Detail $view $item.Title $output
        if ($errors) { Add-Detail $view 'Messaggi del sistema' $errors }
        if ($item.Process.ExitCode -ne 0) {
            Add-Detail $view 'Esito' "Comando terminato con codice $($item.Process.ExitCode). Leggi il messaggio riportato sopra."
        } elseif (!$output) {
            Add-Detail $view 'Esito' 'Il controllo è terminato senza righe da mostrare.'
        }
        Reset-Scroll $view
        $status.Text = 'Controllo completato. Confronta i dati con il sintomo.'
    } catch { $item.View.Text = $_.Exception.Message }
    finally {
        $item.Process.Dispose()
        $script:workItem = $null
        Update-CheckActions
        Update-GuideButtons
    }
})

function Start-Read([string]$Program, [string]$Arguments, [string]$Caption, [Text.Encoding]$Encoding, $View = $checkView, $Page = $pageChecks) {
    if ($script:workItem) { Alert 'Attendi la conclusione del controllo in corso.'; return }
    $start = New-Object Diagnostics.ProcessStartInfo
    $start.FileName = $Program
    $start.Arguments = $Arguments
    $start.WorkingDirectory = $winSystem
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $Encoding
    $start.StandardErrorEncoding = $Encoding
    $proc = New-Object Diagnostics.Process
    $proc.StartInfo = $start
    try {
        [void]$proc.Start()
        $script:workItem = @{Process=$proc;Output=$proc.StandardOutput.ReadToEndAsync();Error=$proc.StandardError.ReadToEndAsync();Title=$Caption;View=$View}
        $tabs.SelectedTab = $Page
        $View.Text = "Controllo in corso: $Caption"
        Update-CheckActions
        Update-GuideButtons
        $status.Text = 'Lettura in corso sulla macchina locale.'
        $busyTimer.Start()
    } catch { $proc.Dispose(); Alert "Impossibile avviare il controllo. $($_.Exception.Message)" }
}

$checkCommands = @{
    rapido=@('hostname','versionreg','systeminfo','tasklist','ip','wevt')
    aggiornamenti=@('wua','bits','versionreg','wevt')
    riavvii=@('rebootevents','wevt','versionreg')
    prestazioni=@('tasklist','tasksvc','systeminfo','wevt')
    rete=@('ip','iface','loopback','routes','getmac','arp','netstat','netuse','fwstate')
    stampante=@('spool')
    audio=@('audiosvc','driver')
    periferiche=@('driver','wevt')
    sistema=@('hostname','whoami','versionreg','systeminfo','groups','policy')
}
$readIds = @($checkCommands.Values | ForEach-Object { $_ } | Sort-Object -Unique)
$script:checkCase = $null
$script:availableCheckCommands = @()

$portfolioCommands = @{ip='ipconfig /all'; spool='sc.exe query Spooler'}
function Test-CmdCheck($Item) {
    return $Item -and $Item.Action -eq 'Leggi' -and $portfolioCommands.ContainsKey([string]$Item.Id) -and $Item.Command -ceq $portfolioCommands[$Item.Id]
}

function Update-CheckActions {
    $index = $checkCmdCombo.SelectedIndex
    $runCheck.Enabled = !$script:workItem -and (!$script:checkCase -or [bool]$script:checkCase.Check)
    $runCheckCmd.Enabled = !$script:workItem -and $index -ge 0
    $resetCheckCase.Enabled = [bool]$script:checkCase
    $cmdPurpose.Text = if ($index -ge 0) {
        $item = $script:availableCheckCommands[$index]
        "$($item.Purpose)`r`nAl cliente: $($item.Say)"
    } else { 'Per questa casistica consulta i passaggi della scheda In chiamata.' }
}

function Update-CheckCommands {
    $key = $checkKeys[$checkCombo.SelectedIndex]
    $selected = $script:checkCase
    $ids = if ($selected) { $selected.Commands } else { $checkCommands[$key] }
    $script:availableCheckCommands = @($ids | ForEach-Object { $commandById[$_] } | Where-Object { Test-CmdCheck $_ })
    if (!$script:availableCheckCommands.Count -and $selected -and $selected.Check) {
        $script:availableCheckCommands = @($checkCommands[$selected.Check] | ForEach-Object { $commandById[$_] } | Where-Object { Test-CmdCheck $_ })
    }
    $cmdHeading.Text = if ($selected) { "Comandi CMD · $($selected.Title)" } else { 'Comandi CMD per il controllo scelto' }
    $checkCmdCombo.Items.Clear()
    foreach ($item in $script:availableCheckCommands) { [void]$checkCmdCombo.Items.Add("$($item.Command)  ·  $($item.Name)") }
    if ($script:availableCheckCommands.Count) { $checkCmdCombo.SelectedIndex = 0 }
    Update-CheckActions
}

function Invoke-CmdCheck($Item, $View = $checkView, $Page = $pageChecks) {
    if (Test-CmdCheck $Item) {
        $oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
        Start-Read (Join-Path $winSystem 'cmd.exe') ('/d /c ' + $portfolioCommands[$Item.Id]) "$($Item.Name) · $($Item.Command)" $oem $View $Page
    }
}

$checkCombo.Add_SelectedIndexChanged({ $script:checkCase = $null; Update-CheckCommands })
$resetCheckCase.Add_Click({ $script:checkCase = $null; Update-CheckCommands })
$checkCmdCombo.Add_SelectedIndexChanged({ Update-CheckActions })
$runCheckCmd.Add_Click({
    if ($checkCmdCombo.SelectedIndex -ge 0) { Invoke-CmdCheck $script:availableCheckCommands[$checkCmdCombo.SelectedIndex] }
})
Update-CheckCommands
$runCheck.Add_Click({
    $key = $checkKeys[$checkCombo.SelectedIndex]
    $powershell = Join-Path $winSystem 'WindowsPowerShell\v1.0\powershell.exe'
    $backend = Join-Path $PSScriptRoot 'Toolkit.ps1'
    Start-Read $powershell ('-NoLogo -NoProfile -File "{0}" -Controllo {1}' -f $backend,$key) $checkList[$key] ([Text.Encoding]::UTF8)
})

function Selected-Case {
    if ($caseList.SelectedIndex -ge 0) { return $script:shownCases[$caseList.SelectedIndex] }
}
function Selected-Command {
    if ($commandList.SelectedIndex -ge 0) { return $script:shownCommands[$commandList.SelectedIndex] }
}
function Show-CaseView {
    $item = Selected-Case
    $caseView.Clear()
    $caseCommands.Enabled = $item -and $item.Commands.Count -gt 0
    $caseTicket.Enabled = [bool]$item
    $caseGuide.Enabled = [bool]$item
    $caseCheck.Enabled = [bool]($item -and ($item.Check -or @($item.Commands | Where-Object { $_ -in $readIds }).Count))
    if (!$item) { $caseView.Text = 'Prova un sintomo come «stampante offline», «PC lento» o «aggiornamento non riuscito».'; return }
    Add-Detail $caseView ('{0:00}  {1}' -f $item.Number,$item.Title) $item.Ask
    Add-Detail $caseView 'Cosa dire al cliente' $item.Say
    Add-Detail $caseView 'Passaggi da seguire' ($item.Steps -join "`r`n")
    if ($item.Branches.Count) {
        $branchText = $item.Branches | ForEach-Object { "$($_.Result) → $($_.Next)" }
        Add-Detail $caseView 'Se vedi questo, procedi così' ($branchText -join "`r`n")
    }
    Add-Detail $caseView 'Alternativa' $item.Alternative
    Add-Detail $caseView 'Prova sul momento' $item.Live
    Add-Detail $caseView 'Da registrare nel ticket' $item.Ticket
    Reset-Scroll $caseView
}
function Update-Cases {
    $script:shownCases = @(Find-Cases $search.Text ([string]$categories.SelectedItem))
    $caseList.BeginUpdate()
    try {
        $caseList.Items.Clear()
        foreach ($item in $script:shownCases) { [void]$caseList.Items.Add(('{0:00}  {1}' -f $item.Number,$item.Title)) }
        if ($script:shownCases.Count) { $caseList.SelectedIndex = 0 }
    } finally { $caseList.EndUpdate() }
    $countLabel.Text = if ($script:shownCases.Count) { "$($script:shownCases.Count) schede  ·  Cerca per sintomo o numero" } else { 'Nessuna corrispondenza' }
    Show-CaseView
}

function Show-CommandView {
    $item = Selected-Command
    $commandView.Clear()
    $toolOpen.Visible = Can-Open $item
    $toolRun.Visible = Test-CmdCheck $item
    $toolCopy.Visible = [bool]$item
    $toolLink.Visible = $item -and $toolsExternal.ContainsKey($item.Id)
    if (!$item) { $commandView.Text = 'Cerca un nome, per esempio Spooler o msinfo32.'; return }
    Add-Detail $commandView $item.Name $item.Purpose
    $location = if ($item.Action -eq 'Windows' -and $item.Command -match ':$|^ms-settings:') { 'Pulsante Apri strumento' } else { $item.Where }
    Add-Detail $commandView 'Dove si apre o si scrive' "$location  ·  $($item.Command)"
    Add-Detail $commandView 'Cosa dire al cliente' ('«' + $item.Say + '»')
    if ($item.Action -eq 'IT') { Add-Detail $commandView 'Quando usarlo' 'Con la procedura e i permessi previsti dallʼIT. Se serve un riavvio, concorda il momento con il cliente.' }
    elseif ($item.Action -eq 'Manuale') { Add-Detail $commandView 'Come usarlo' 'Copia il comando e sostituisci gli eventuali segnaposto con i dati autorizzati per il caso.' }
    elseif ($toolsExternal.ContainsKey($item.Id)) {
        $path = Find-External $item.Id
        $toolState = if ($path) { 'Trovato sul PC. Il Toolkit verifica la firma prima di aprirlo.' } else { 'Disponibile dalla pagina ufficiale. Dopo averlo installato o estratto, riapri qui il comando.' }
        Add-Detail $commandView 'Disponibilità' $toolState
    }
    Reset-Scroll $commandView
}
$script:commandScope = $null
function Update-Commands {
    $source = if ($null -ne $script:commandScope) { $script:commandScope | ForEach-Object { $commandById[$_] } } else { $resources.Commands }
    $term = Normalize-Search $commandSearch.Text
    $script:shownCommands = @($source | Where-Object { !$term -or (Normalize-Search "$($_.Name) $($_.Command) $($_.Where)").Contains($term) })
    $commandList.BeginUpdate()
    try {
        $commandList.Items.Clear()
        $script:shownCommands | ForEach-Object { [void]$commandList.Items.Add("$($_.Name)  ·  $($_.Where)") }
        if ($script:shownCommands.Count) { $commandList.SelectedIndex = 0 }
    } finally { $commandList.EndUpdate() }
    Show-CommandView
}
$search.Add_TextChanged({ Update-Cases })
$categories.Add_SelectedIndexChanged({ Update-Cases })
$caseList.Add_SelectedIndexChanged({ Show-CaseView })
$caseTicket.Add_Click({ $item=Selected-Case; if ($item) { Show-Ticket $item } })
$caseCheck.Add_Click({
    $item = Selected-Case
    if (!$item) { return }
    $checkCombo.SelectedIndex = if ($item.Check) { [array]::IndexOf($checkKeys,$item.Check) } else { 0 }
    $script:checkCase = $item
    Update-CheckCommands
    $tabs.SelectedTab = $pageChecks
})
$caseCommands.Add_Click({
    $item = Selected-Case
    if (!$item) { return }
    $script:commandScope = @($item.Commands)
    $commandTitle.Text = "Comandi · $($item.Title)"
    $commandSearch.Clear()
    Update-Commands
    $tabs.SelectedTab = $pageCommands
})
$commandSearch.Add_TextChanged({ Update-Commands })
$commandList.Add_SelectedIndexChanged({ Show-CommandView })
$allCommands.Add_Click({
    $script:commandScope = $null
    $commandTitle.Text = 'Libreria dei comandi e delle app'
    $commandSearch.Clear()
    Update-Commands
})
$toolOpen.Add_Click({ Open-Tool (Selected-Command) })
$toolLink.Add_Click({
    $item = Selected-Command
    if ($item -and $toolsExternal.ContainsKey($item.Id)) { Start-Process $toolsExternal[$item.Id][2] }
})
$toolCopy.Add_Click({ $item=Selected-Command; if ($item) { Copy-Text $item.Command } })
$toolRun.Add_Click({ Invoke-CmdCheck (Selected-Command) })

. (Join-Path $PSScriptRoot 'Percorso.ps1')

$window.Add_FormClosed({
    $busyTimer.Stop()
    $busyTimer.Dispose()
    if ($script:workItem) { $script:workItem.Process.Dispose() }
})
Update-Cases
Update-Commands

if ($Verifica) {
    if ($cases.Count -ne 2 -or $commandById.Count -ne 2) { throw 'Dati demo non caricati.' }
    foreach ($item in $cases) {
        if (@(Get-GuideSteps $item).Count -lt 2) { throw 'Percorso demo incompleto.' }
        foreach ($id in $item.Commands) {
            if (!(Test-CmdCheck $commandById[$id])) { throw 'Comando demo non valido.' }
        }
        $search.Text = [string]$item.Title
        if (!(Selected-Case)) { throw 'Ricerca demo senza risultato.' }
    }
    Write-Output 'Interfaccia, ricerca e percorsi demo verificati.'
    $window.Dispose()
    return
}

try { [void]$window.ShowDialog() }
finally { $window.Dispose(); $boldFont.Dispose(); $bodyFont.Dispose() }
