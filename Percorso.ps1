$guidedData = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'Percorsi guidati.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$guidedByCase = @{}
foreach ($flow in $guidedData) { $guidedByCase[[int]$flow.Case] = $flow }

$guideGrid = New-Grid 1 6
Add-Column $guideGrid 100
Add-Row $guideGrid Absolute 35
Add-Row $guideGrid Absolute 28
Add-Row $guideGrid Percent 100
Add-Row $guideGrid Absolute 25
Add-Row $guideGrid Absolute 55
Add-Row $guideGrid Absolute 92
$pageGuide.Controls.Add($guideGrid)
$guideTitle = New-Label 'Percorso guidato' 15 $true
$guideProgress = New-Label '' 10
$guideProgress.ForeColor = $muted
$guideGrid.Controls.Add($guideTitle,0,0)
$guideGrid.Controls.Add($guideProgress,0,1)
$guideContent = New-Grid 2 1
Add-Column $guideContent 62
Add-Column $guideContent 38
$guideText = New-Detail
$guideText.AccessibleName = 'Istruzioni del passaggio'
$guideResult = New-Detail
$guideResult.AccessibleName = 'Risultato del comando CMD'
$guideContent.Controls.Add($guideText,0,0)
$guideContent.Controls.Add($guideResult,1,0)
$guideGrid.Controls.Add($guideContent,0,2)
$guideGrid.Controls.Add((New-Label 'Annota la risposta o il risultato per il ticket' 9),0,3)
$guideNote = New-Object Windows.Forms.TextBox
$guideNote.Dock = 'Fill'
$guideNote.Multiline = $true
$guideNote.ScrollBars = 'Vertical'
$guideNote.AccessibleName = 'Risposta del cliente o esito della verifica'
$guideGrid.Controls.Add($guideNote,0,4)
$guideActions = New-Actions
$guideBack = New-Button 'Indietro'
$guideRun = New-Button 'Esegui CMD su questo PC'
$guideNext = New-Button 'Passo successivo' $true
$guideBranch = New-Button ''
$guideRetest = New-Button 'Vai alla prova finale'
$guideDone = New-Button 'Il cliente conferma'
$guideTicket = New-Button 'Prepara ticket'
foreach ($button in @($guideBack,$guideRun,$guideNext,$guideBranch,$guideRetest,$guideDone,$guideTicket)) {
    $guideActions.Controls.Add($button)
}
$guideGrid.Controls.Add($guideActions,0,5)
$script:guide = $null
$guideCommandLook = @{
    ip='Leggi IPv4, gateway e DHCP nella scheda in uso. Una scheda disconnessa non rappresenta la connessione del cliente.'
    iface='Individua la scheda in uso e leggi la colonna Stato.'
    loopback='Una risposta da 127.0.0.1 verifica il percorso IP locale del PC. Controlla il servizio a parte.'
    routes='Individua la rotta predefinita 0.0.0.0 e confronta gateway e interfaccia con la rete in uso.'
    netstat='Cerca la porta o il PID atteso. Distingui una porta in ascolto da una connessione stabilita.'
    netuse='Cerca il percorso di rete segnalato e leggi lo stato della connessione.'
    fwstate='Leggi lo stato e il profilo di rete applicabile. Annota il risultato per il team IT.'
    wevt='Confronta orario, origine e ID degli eventi con il momento in cui il cliente ha visto il problema.'
    driver='Cerca il nome del driver o del dispositivo segnalato e annota i dati utili al tecnico.'
    tasklist='Cerca il nome del programma e il relativo PID. Per lʼuso di CPU e RAM controlla Gestione attività.'
    tasksvc='Cerca il servizio o il processo interessato e annota nome e PID.'
    spool='Cerca RUNNING o STOPPED e confronta lo stato con il problema della coda.'
    whoami='Controlla se lʼaccount Windows visualizzato è quello atteso. Per unʼapp verifica anche lʼaccount mostrato nellʼapp.'
    groups='Cerca il gruppo richiesto dalla procedura e confrontalo con i permessi previsti.'
    policy='Verifica se il criterio utente previsto compare nel riepilogo e annota il nome.'
}

function Get-GuideSteps($CaseItem) {
    if ($guidedByCase.ContainsKey([int]$CaseItem.Number)) { return $guidedByCase[[int]$CaseItem.Number].Steps }
    [pscustomobject]@{
        Title='Domande al cliente'; Task=$CaseItem.Ask; Say=$CaseItem.Say
        Look='Annota quando succede, cosa vede il cliente e chi è coinvolto.'
    }
    foreach ($instruction in $CaseItem.Steps) {
        $task = $instruction -replace '^\s*\d+[.)]\s*',''
        $command = $CaseItem.Commands | ForEach-Object { $commandById[$_] } | Where-Object {
            (Test-CmdCheck $_) -and $task.IndexOf($_.Command,[StringComparison]::OrdinalIgnoreCase) -ge 0
        } | Select-Object -First 1
        [pscustomobject]@{
            Title='Controllo della casistica'; Task=$task; Cmd=$command.Id
            Look=if ($command -and $guideCommandLook.ContainsKey($command.Id)) { $guideCommandLook[$command.Id] } else { 'Registra il messaggio o il risultato prima di passare alla verifica successiva.' }
        }
    }
    foreach ($id in $CaseItem.Commands) {
        $cmd = $commandById[$id]
        if (!(Test-CmdCheck $cmd) -or ($CaseItem.Steps -join ' ').IndexOf($cmd.Command,[StringComparison]::OrdinalIgnoreCase) -ge 0) { continue }
        [pscustomobject]@{
            Title=$cmd.Name; Task='Se il sintomo persiste e il comando è pertinente, eseguilo sul PC interessato.'; Cmd=$id
            Look=if ($guideCommandLook.ContainsKey($id)) { $guideCommandLook[$id] } else { 'Annota il dato prodotto e confrontalo con il sintomo riferito.' }
        }
    }
    if ($CaseItem.Alternative) { [pscustomobject]@{Title='Alternativa';Task=$CaseItem.Alternative} }
    if ($CaseItem.Live) { [pscustomobject]@{Title='Ultima verifica della scheda';Task=$CaseItem.Live} }
}

function Update-GuideButtons {
    $g = $script:guide
    $ready = $g -and !$script:workItem
    $step = if ($g) { $g.Steps[$g.Index] }
    $active = $ready -and !$g.Closed
    $guideBack.Enabled = $ready -and $g.History.Count -gt 0
    $guideNext.Visible = $g -and $step.Kind -notin @('retest','ticket') -and !$g.Closed
    $guideNext.Enabled = $active
    $guideBranch.Visible = $g -and [bool]$step.BranchLabel -and !$g.Closed
    $guideBranch.Text = if ($step.BranchLabel) { $step.BranchLabel } else { '' }
    $guideBranch.Enabled = $active
    $guideRetest.Visible = $g -and $g.Index -gt 0 -and $step.Kind -notin @('retest','ticket') -and !$g.Closed
    $guideRetest.Enabled = $active
    $guideDone.Visible = $g -and $step.Kind -eq 'retest' -and !$g.Closed
    $guideDone.Enabled = $active
    $guideTicket.Visible = $g -and $step.Kind -in @('retest','ticket') -and !$g.Closed
    $guideTicket.Enabled = $active
    $guideNote.Enabled = [bool]($g -and !$g.Closed)
    $guideRun.Visible = $g -and $step.Cmd -and (Test-CmdCheck $commandById[$step.Cmd]) -and !$g.Closed
    $guideRun.Enabled = $active
}

function Save-GuideStep {
    if (!$script:guide -or $script:guide.Closed) { return }
    $script:guide.Notes[$script:guide.Index] = $guideNote.Text.Trim()
    if ($script:guide.Steps[$script:guide.Index].Cmd) { $script:guide.Outputs[$script:guide.Index] = $guideResult.Text }
}

function Show-GuideStep {
    $g = $script:guide
    $guideText.Clear()
    $guideResult.Text = 'Il risultato dei comandi lanciati su questo PC comparirà qui.'
    $guideNote.Clear()
    if (!$g) {
        $guideProgress.Text = 'Scegli una scheda da In chiamata.'
        $guideText.Text = 'Apri In chiamata, cerca il sintomo e premi Avvia percorso guidato.'
        Update-GuideButtons
        return
    }
    $guideTitle.Text = $g.Case.Title
    $step = $g.Steps[$g.Index]
    if ($g.Closed) {
        $guideProgress.Text = 'Risoluzione confermata dal cliente'
        Add-Detail $guideText 'Chiusura' 'Riassumi la soluzione al cliente e registra la prova riuscita nella pratica.'
    } else {
        $guideProgress.Text = "Passaggio $($g.Index+1) di $($g.Steps.Count)"
        Add-Detail $guideText $step.Title $step.Task
        $cmd = if ($step.Cmd) { $commandById[$step.Cmd] }
        if ($cmd) { Add-Detail $guideText 'Comando e funzione' "$($cmd.Command)`r`n$($cmd.Purpose)" }
        Add-Detail $guideText 'Cosa controllare' $step.Look
        Add-Detail $guideText 'Come proseguire' $step.Decision
        $say = if ($step.Say) { $step.Say } elseif ($cmd) { $cmd.Say }
        Add-Detail $guideText 'Cosa dire al cliente' $say
        if ($g.Outputs.ContainsKey($g.Index)) { $guideResult.Text = $g.Outputs[$g.Index] }
        $guideNote.Text = [string]$g.Notes[$g.Index]
    }
    Reset-Scroll $guideText
    Update-GuideButtons
}

function Open-GuidedCase($CaseItem) {
    if (!$CaseItem -or $script:workItem) { return }
    if ($script:guide -and $script:guide.Case.Number -eq $CaseItem.Number -and !$script:guide.Closed) {
        Save-GuideStep
    } else {
        $flow = $guidedByCase[[int]$CaseItem.Number]
        $retest = if ($flow.Retest) { $flow.Retest } elseif ($CaseItem.Category -in @('Commerciale','Comunicazione')) {
            'Riepiloga la soluzione concordata e chiedi al cliente di confermare se la richiesta è stata soddisfatta.'
        } else { 'Chiedi al cliente di ripetere lʼoperazione che dava errore e di confermarti lʼesito.' }
        $steps = @(Get-GuideSteps $CaseItem) + @(
            [pscustomobject]@{Id='retest';Kind='retest';Title='Verifica finale con il cliente';Task=$retest;Decision='Se il cliente conferma la risoluzione, premi Il cliente conferma. Se il problema persiste, premi Prepara ticket.'}
            [pscustomobject]@{Id='ticket';Kind='ticket';Title='Passa il caso al team competente';Task=$CaseItem.Ticket;Look='Indica lʼimpatto, le verifiche fatte e il prossimo aggiornamento previsto.'}
        )
        $script:guide = @{Case=$CaseItem;Steps=$steps;Index=0;Notes=@{};Outputs=@{};History=(New-Object 'System.Collections.Generic.Stack[int]');Closed=$false}
    }
    Show-GuideStep
    $tabs.SelectedTab = $pageGuide
}

function Move-Guide([string]$Destination) {
    $g = $script:guide
    if (!$g -or $g.Closed -or $script:workItem) { return }
    $next = if ($Destination) {
        for ($i=0; $i -lt $g.Steps.Count; $i++) { if ($g.Steps[$i].Id -eq $Destination) { $i; break } }
    } else { $g.Index + 1 }
    if ($null -eq $next -or $next -ge $g.Steps.Count) { return }
    Save-GuideStep
    $g.History.Push($g.Index)
    $g.Index = $next
    Show-GuideStep
}

function Get-GuideTicketNotes {
    $g = $script:guide
    $summary = foreach ($i in ($g.Notes.Keys | Sort-Object)) {
        if ($g.Notes[$i]) { "- $($g.Steps[$i].Title): $($g.Notes[$i])" }
    }
    return ($summary -join "`r`n")
}

$caseGuide.Add_Click({ Open-GuidedCase (Selected-Case) })
$checkGuide = New-Button 'Percorso passo passo'
$resultRow.Controls.Add($checkGuide)
$checkGuide.Add_Click({
    if ($script:checkCase) { Open-GuidedCase $script:checkCase; return }
    $key = $checkKeys[$checkCombo.SelectedIndex]
    $match = $cases | Where-Object Check -eq $key | Select-Object -First 1
    if ($match) { Open-GuidedCase $match }
    else { $tabs.SelectedTab = $pageCall }
})
$guideNext.Add_Click({ Move-Guide $script:guide.Steps[$script:guide.Index].Next })
$guideBranch.Add_Click({ Move-Guide $script:guide.Steps[$script:guide.Index].BranchTo })
$guideRetest.Add_Click({ Move-Guide 'retest' })
$guideBack.Add_Click({
    if (!$script:guide -or !$script:guide.History.Count -or $script:workItem) { return }
    Save-GuideStep
    $script:guide.Closed = $false
    $script:guide.Index = $script:guide.History.Pop()
    Show-GuideStep
})
$guideRun.Add_Click({
    $step = $script:guide.Steps[$script:guide.Index]
    if ($step.Cmd) { Invoke-CmdCheck $commandById[$step.Cmd] $guideResult $pageGuide }
})
$guideTicket.Add_Click({
    Save-GuideStep
    Show-Ticket $script:guide.Case (Get-GuideTicketNotes)
})
$guideDone.Add_Click({
    Save-GuideStep
    $script:guide.Closed = $true
    Show-GuideStep
})
Show-GuideStep
