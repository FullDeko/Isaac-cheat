Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Planetarium Tools GUI. The Lua mod is the source of truth; this window only
# writes a small request into the mod's save bridge.
$c = @{
    Bg = [System.Drawing.ColorTranslator]::FromHtml('#0B0A12'); Panel = [System.Drawing.ColorTranslator]::FromHtml('#15121F')
    Panel2 = [System.Drawing.ColorTranslator]::FromHtml('#1D182A'); Border = [System.Drawing.ColorTranslator]::FromHtml('#332842')
    Text = [System.Drawing.ColorTranslator]::FromHtml('#F5F0FF'); Muted = [System.Drawing.ColorTranslator]::FromHtml('#A99EBB')
    Accent = [System.Drawing.ColorTranslator]::FromHtml('#C7A4FF'); AccentDark = [System.Drawing.ColorTranslator]::FromHtml('#8D67C8')
    Good = [System.Drawing.ColorTranslator]::FromHtml('#78D6A0'); Warn = [System.Drawing.ColorTranslator]::FromHtml('#E9BE72')
}
$font = New-Object System.Drawing.Font('Segoe UI', 10); $fontSmall = New-Object System.Drawing.Font('Segoe UI', 9)
$fontBold = New-Object System.Drawing.Font('Segoe UI Semibold', 10); $fontTitle = New-Object System.Drawing.Font('Segoe UI Semibold', 24)

function New-Label([string]$text, [int]$size = 10, [bool]$bold = $false) {
    $l = New-Object System.Windows.Forms.Label; $l.Text = $text; $l.AutoSize = $true; $l.ForeColor = $c.Text
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $l.Font = New-Object System.Drawing.Font('Segoe UI', [single]$size, $style); return $l
}
function New-Button([string]$text, [bool]$primary = $false) {
    $b = New-Object System.Windows.Forms.Button; $b.Text = $text; $b.AutoSize = $true; $b.Height = 36
    $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = if ($primary) { 0 } else { 1 }; $b.FlatAppearance.BorderColor = $c.Border
    $b.BackColor = if ($primary) { $c.Accent } else { $c.Panel2 }; $b.ForeColor = if ($primary) { $c.Bg } else { $c.Text }
    $b.Cursor = [System.Windows.Forms.Cursors]::Hand; $b.Padding = [System.Windows.Forms.Padding]::new(12, 0, 12, 0); return $b
}
function New-PageHeader($page, [string]$heading, [string]$description) {
    $h = New-Label $heading 16 $true; $h.Location = [System.Drawing.Point]::new(0, 0); $page.Controls.Add($h)
    $d = New-Label $description 9; $d.ForeColor = $c.Muted; $d.Location = [System.Drawing.Point]::new(0, 31); $page.Controls.Add($d)
}

$form = New-Object System.Windows.Forms.Form; $form.Text = 'Planetarium Tools'; $form.StartPosition = 'CenterScreen'
$form.ClientSize = [System.Drawing.Size]::new(980, 680); $form.MinimumSize = [System.Drawing.Size]::new(900, 620)
$form.BackColor = $c.Bg; $form.ForeColor = $c.Text; $form.Font = $font; $form.AutoScaleMode = 'Dpi'
$shell = New-Object System.Windows.Forms.TableLayoutPanel; $shell.Dock = 'Fill'; $shell.ColumnCount = 2; $shell.RowCount = 1
$shell.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Absolute', 210)) | Out-Null; $shell.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 100)) | Out-Null; $form.Controls.Add($shell)

$sidebar = New-Object System.Windows.Forms.Panel; $sidebar.Dock = 'Fill'; $sidebar.BackColor = $c.Panel; $shell.Controls.Add($sidebar, 0, 0)
$brand = New-Label 'PLANETARIUM' 16 $true; $brand.ForeColor = $c.Accent; $brand.Location = [System.Drawing.Point]::new(22, 24); $sidebar.Controls.Add($brand)
$brand2 = New-Label 'TOOLS  /  v1.1' 8; $brand2.ForeColor = $c.Muted; $brand2.Location = [System.Drawing.Point]::new(23, 51); $sidebar.Controls.Add($brand2)
$nav = New-Object System.Windows.Forms.FlowLayoutPanel; $nav.FlowDirection = 'TopDown'; $nav.WrapContents = $false; $nav.Dock = 'Top'; $nav.Height = 190; $nav.Location = [System.Drawing.Point]::new(12, 95); $sidebar.Controls.Add($nav)
$navButtons = @{}
$characterNav = New-Button '04   CHARACTERS'; $characterNav.Width = 180; $characterNav.TextAlign = 'MiddleLeft'; $characterNav.FlatAppearance.BorderSize = 0; $characterNav.Tag = 'characters'
foreach ($item in @(@('run','RUN  /  ИЗМЕНЕНИЯ'), @('items','ITEMS  /  ПРЕДМЕТЫ'), @('travel','TRAVEL  /  ПЕРЕХОД'))) {
    $b = New-Button $item[1]; $b.Width = 180; $b.TextAlign = 'MiddleLeft'; $b.FlatAppearance.BorderSize = 0; $b.Tag = $item[0]
    $nav.Controls.Add($b); $navButtons[$item[0]] = $b
}
$nav.Controls.Add($characterNav); $navButtons['characters'] = $characterNav
$navButtons.run.BackColor = $c.AccentDark
$hint = New-Label "Одиночный забег`n`nОткрой мод в игре,`nзатем используй кнопки`nсправа. Консоль не нужна." 9; $hint.ForeColor = $c.Muted; $hint.Location = [System.Drawing.Point]::new(23, 500); $sidebar.Controls.Add($hint)

$content = New-Object System.Windows.Forms.Panel; $content.Dock = 'Fill'; $content.Padding = [System.Windows.Forms.Padding]::new(30, 26, 30, 20); $shell.Controls.Add($content, 1, 0)
$title = New-Label 'Control center' 24 $true; $title.Location = [System.Drawing.Point]::new(30, 24); $content.Controls.Add($title)
$subtitle = New-Label 'Управление забегом без ручного ввода команд' 10; $subtitle.ForeColor = $c.Muted; $subtitle.Location = [System.Drawing.Point]::new(32, 63); $content.Controls.Add($subtitle)
$statusCard = New-Object System.Windows.Forms.Panel; $statusCard.BackColor = $c.Panel2; $statusCard.Location = [System.Drawing.Point]::new(30, 95); $statusCard.Size = [System.Drawing.Size]::new(680, 45); $content.Controls.Add($statusCard)
$statusDot = New-Label '●' 13 $true; $statusDot.ForeColor = $c.Warn; $statusDot.Location = [System.Drawing.Point]::new(14, 11); $statusCard.Controls.Add($statusDot)
$status = New-Label 'Игра не обнаружена — запусти одиночный забег с модом' 9; $status.ForeColor = $c.Muted; $status.Location = [System.Drawing.Point]::new(37, 13); $statusCard.Controls.Add($status)
$pages = @{}
$characterPage = New-Object System.Windows.Forms.Panel; $characterPage.Location = [System.Drawing.Point]::new(30, 160); $characterPage.Size = [System.Drawing.Size]::new(680, 440); $characterPage.AutoScroll = $true; $characterPage.Visible = $false; $content.Controls.Add($characterPage); $pages['characters'] = $characterPage
$characterHeader = New-Label 'CHARACTERS' 16 $true; $characterHeader.Location = [System.Drawing.Point]::new(0, 0); $characterPage.Controls.Add($characterHeader)
$characterDescription = New-Label 'Choose a normal or Tainted character. The choice is reused in future runs.' 9; $characterDescription.ForeColor = $c.Muted; $characterDescription.Location = [System.Drawing.Point]::new(0, 31); $characterPage.Controls.Add($characterDescription)
$loadCharacters = New-Object System.Windows.Forms.CheckBox
$loadCharacters.AutoSize = $true
$characterPicker = New-Object System.Windows.Forms.ComboBox; $characterPicker.DropDownStyle='DropDownList'; $characterPicker.Width=620; $characterPicker.DropDownHeight=300; $characterPicker.DisplayMember='Name'; $characterPicker.BackColor=$c.Panel2; $characterPicker.ForeColor=$c.Text; $characterPicker.Location=[System.Drawing.Point]::new(0, 120); $characterPage.Controls.Add($characterPicker)
$chooseCharacter = New-Button 'USE AND REMEMBER CHARACTER' $true; $chooseCharacter.Location=[System.Drawing.Point]::new(0, 170); $characterPage.Controls.Add($chooseCharacter)
foreach ($key in @('run','items','travel')) { $p = New-Object System.Windows.Forms.Panel; $p.Location = [System.Drawing.Point]::new(30, 160); $p.Size = [System.Drawing.Size]::new(680, 440); $p.AutoScroll = $true; $p.Visible = ($key -eq 'run'); $content.Controls.Add($p); $pages[$key] = $p }
New-PageHeader $pages.run 'Быстрые изменения' 'Добавь ресурсы или установи бонус урона за один запрос.'
New-PageHeader $pages.items 'Каталог предметов' 'Загрузи предметы из текущего запуска и выбери нужный тир.'
New-PageHeader $pages.travel 'Переход по комнатам' 'Телепортируйся в доступную комнату текущего этажа.'

$fields = @(
    @{Key='hp'; Label='Красные сердца'; Min=0; Max=12; Step=0.5; Decimals=1}, @{Key='soul'; Label='Синие сердца'; Min=0; Max=12; Step=0.5; Decimals=1},
    @{Key='containers'; Label='Контейнеры'; Min=0; Max=12; Step=1; Decimals=0}, @{Key='coins'; Label='Монеты'; Min=0; Max=99; Step=1; Decimals=0},
    @{Key='bombs'; Label='Бомбы'; Min=0; Max=99; Step=1; Decimals=0}, @{Key='keys'; Label='Ключи'; Min=0; Max=99; Step=1; Decimals=0},
    @{Key='damage'; Label='Бонус урона'; Min=-10000; Max=10000; Step=0.1; Decimals=2}
)
$inputs = @{}; $grid = New-Object System.Windows.Forms.TableLayoutPanel; $grid.Location = [System.Drawing.Point]::new(0, 65); $grid.Size = [System.Drawing.Size]::new(650, 245); $grid.ColumnCount = 2; $grid.RowCount = $fields.Count
$grid.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 65)) | Out-Null; $grid.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 35)) | Out-Null; $pages.run.Controls.Add($grid)
foreach ($field in $fields) {
    $label = New-Label $field.Label; $label.Anchor = 'Left'; $grid.Controls.Add($label)
    $input = New-Object System.Windows.Forms.NumericUpDown; $input.Minimum = [decimal]$field.Min; $input.Maximum = [decimal]$field.Max; $input.Increment = [decimal]$field.Step; $input.DecimalPlaces = $field.Decimals; $input.Dock = 'Fill'; $input.BackColor = $c.Panel2; $input.ForeColor = $c.Text; $input.BorderStyle = 'FixedSingle'; $grid.Controls.Add($input); $inputs[$field.Key] = $input
}
$apply = New-Button 'ПРИМЕНИТЬ ИЗМЕНЕНИЯ' $true; $apply.Location = [System.Drawing.Point]::new(0, 330); $apply.Width = 240; $pages.run.Controls.Add($apply)
$includeItem = New-Object System.Windows.Forms.CheckBox; $includeItem.Text = 'Добавить выбранный предмет'; $includeItem.ForeColor = $c.Text; $includeItem.AutoSize = $true; $includeItem.Location = [System.Drawing.Point]::new(0, 380); $pages.run.Controls.Add($includeItem)

$tier = New-Object System.Windows.Forms.ComboBox; $tier.DropDownStyle='DropDownList'; $tier.Width=180; $tier.Items.AddRange(@('Тир 1','Тир 2','Тир 3','Тир 4')); $tier.SelectedIndex=3; $tier.BackColor=$c.Panel2; $tier.ForeColor=$c.Text; $tier.Location=[System.Drawing.Point]::new(0,70); $pages.items.Controls.Add($tier)
$loadCatalog = New-Button 'ЗАГРУЗИТЬ КАТАЛОГ'; $loadCatalog.Location=[System.Drawing.Point]::new(195,68); $pages.items.Controls.Add($loadCatalog)
$itemPicker = New-Object System.Windows.Forms.ComboBox; $itemPicker.DropDownStyle='DropDownList'; $itemPicker.Width=620; $itemPicker.DropDownHeight=300; $itemPicker.BackColor=$c.Panel2; $itemPicker.ForeColor=$c.Text; $itemPicker.Location=[System.Drawing.Point]::new(0,120); $pages.items.Controls.Add($itemPicker)
$useItem = New-Button 'ДОБАВИТЬ В ЗАБЕГ' $true; $useItem.Location=[System.Drawing.Point]::new(0,170); $pages.items.Controls.Add($useItem); $catalog = @{Items=@()}
function Update-ItemPicker { $itemPicker.Items.Clear(); [void]$itemPicker.Items.Add([pscustomobject]@{Id=0;Name='Выбери предмет из каталога'}); foreach($entry in $catalog.Items | Where-Object Tier -eq ($tier.SelectedIndex+1) | Sort-Object Name){[void]$itemPicker.Items.Add($entry)}; $itemPicker.SelectedIndex=0 }
$tier.Add_SelectedIndexChanged({Update-ItemPicker}); Update-ItemPicker

$destination = New-Object System.Windows.Forms.ComboBox; $destination.DropDownStyle='DropDownList'; $destination.Width=400; $destination.Items.AddRange(@('Комната босса','Планетарий','Золотая комната')); $destination.SelectedIndex=0; $destination.BackColor=$c.Panel2; $destination.ForeColor=$c.Text; $destination.Location=[System.Drawing.Point]::new(0,70); $pages.travel.Controls.Add($destination)
$teleport = New-Button 'ТЕЛЕПОРТИРОВАТЬ' $true; $teleport.Location=[System.Drawing.Point]::new(0,125); $pages.travel.Controls.Add($teleport)

$steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath; $connection = @{Game='';File='';Token='';Action=''}
if($steam){$connection.Game=Join-Path $steam 'steamapps/common/The Binding of Isaac Rebirth'}
$browse = New-Button 'ПАПКА ИГРЫ…'; $browse.Location=[System.Drawing.Point]::new(30,570); $content.Controls.Add($browse)
$browse.Add_Click({$picker=New-Object System.Windows.Forms.FolderBrowserDialog;try{$picker.SelectedPath=$connection.Game;if($picker.ShowDialog($form)-eq 'OK'){$connection.Game=$picker.SelectedPath}}finally{$picker.Dispose()}})
function Get-BridgeFile {
    $isaac = Get-Process -Name 'isaac-ng' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $isaac) { return }
    $gameFolder = $connection.Game
    if ($isaac.Path) { $gameFolder = Split-Path -Parent $isaac.Path }
    if (-not $gameFolder) { return }
    Get-ChildItem -LiteralPath (Join-Path $gameFolder 'data/planetarium_tools') -Filter 'save*.dat' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
}
function Send-Request([string[]]$changes,[string]$action){try{$file=Get-BridgeFile;if(-not$file){$status.Text='Связь не найдена. Проверь папку игры и запусти забег с модом.';$statusDot.ForeColor=$c.Warn;return};$raw=[IO.File]::ReadAllText($file.FullName);if($raw -notmatch '\APT1 ready ([\d.-]+) [^\s]+'){$status.Text='Мод занят или ожидает подтверждения в игре.';return};$connection.File=$file.FullName;$connection.Token=$Matches[1];$connection.Action=$action;$temp=$file.FullName+'.'+[guid]::NewGuid().ToString('N')+'.tmp';[IO.File]::WriteAllText($temp,'PT1 request '+$connection.Token+' '+($changes -join ' '),[Text.Encoding]::ASCII);[IO.File]::Replace($temp,$file.FullName,[System.Management.Automation.Language.NullString]::Value);$status.Text='Запрос отправлен. Сними паузу в игре для применения.';$statusDot.ForeColor=$c.Accent;$timer.Start()}catch{$status.Text='Ошибка связи: '+$_.Exception.GetBaseException().Message;$statusDot.ForeColor=$c.Warn}}
$timer=New-Object System.Windows.Forms.Timer; $timer.Interval=400
$timer.Add_Tick({try{if($connection.File -and [IO.File]::Exists($connection.File)){$reply=[IO.File]::ReadAllText($connection.File);if($reply -match '\APT1 ready ([\d.-]+) ([^\s\r\n]+)' -and $Matches[1] -eq $connection.Token){$result=$Matches[2];if($result -eq 'catalog'){$catalog.Items=@(foreach($row in ($reply -split '\r?\n' | Select-Object -Skip 1)){if($row -match '^(\d+)\t([1-4])\t(.+)$'){[pscustomobject]@{Id=[int]$Matches[1];Tier=[int]$Matches[2];Name=$Matches[3]}}});Update-ItemPicker;$status.Text='Каталог загружен: '+$catalog.Items.Count+' предметов.'}else{$status.Text=if($result -eq 'ok'){'Изменения применены.'}{'Ответ мода: '+$result}};$statusDot.ForeColor=$c.Good;$timer.Stop()}}}catch{$timer.Stop()}})
$apply.Add_Click({$args=@();foreach($f in $fields){$v=$inputs[$f.Key].Value;if($v -ne 0){if($f.Key -in @('hp','soul')){$v*=2};$args+='{0}={1}' -f $f.Key,$v.ToString('0.##',[Globalization.CultureInfo]::InvariantCulture)}};if($includeItem.Checked -and $itemPicker.SelectedItem.Id -gt 0){$args+='item='+$itemPicker.SelectedItem.Id};if(-not $args){$status.Text='Выбери хотя бы одно изменение.';return};Send-Request $args 'apply'})
$loadCatalog.Add_Click({Send-Request @('catalog=1') 'catalog'}); $useItem.Add_Click({if($itemPicker.SelectedItem.Id -gt 0){Send-Request @('item='+$itemPicker.SelectedItem.Id) 'item'}else{$status.Text='Сначала загрузи и выбери предмет.'}})
$normalNames = @('Isaac','Magdalene','Cain','Judas','Blue Baby','Eve','Samson','Azazel','Lazarus','Eden','The Lost','Lilith','Keeper','Apollyon','The Forgotten','Bethany','Jacob & Esau')
$normalIds = @(0,1,2,3,4,5,6,7,8,9,10,13,14,15,16,18,19)
function Update-CharacterPicker {
    $characterPicker.Items.Clear()
    for ($i = 0; $i -lt $normalNames.Count; $i++) {
        $id = $normalIds[$i]
        $name = $normalNames[$i]
        if ($loadCharacters.Checked) {
            $id = 21 + $i
            if ($id -eq 37) { $name = 'Jacob' }
            $name = 'Tainted ' + $name
        }
        [void]$characterPicker.Items.Add([pscustomobject]@{Id=$id; Name=$name})
    }
    $characterPicker.SelectedIndex = 0
}
$loadCharacters.Add_CheckedChanged({Update-CharacterPicker})
Update-CharacterPicker
$chooseCharacter.Add_Click({Send-Request @('character='+$characterPicker.SelectedItem.Id) 'character'})
$keyButton = New-Button 'Положить треснутый ключ рядом'
$keyButton.Add_Click({Send-Request @('crackedkey=1') 'key'})
$homeButton = New-Button 'Перейти на этаж Home…'
$homeButton.Add_Click({
    if ([System.Windows.Forms.MessageBox]::Show($form,'Покинуть текущий этаж и перейти в Home за текущего персонажа?', 'Переход в Home','YesNo') -eq 'Yes') {
        Send-Request @('home=1') 'home'
    }
})
$teleport.Add_Click({$key=switch($destination.SelectedIndex){0{'boss=1'}1{'planetarium=1'}2{'treasure=1'}};Send-Request @($key) 'travel'})
foreach($key in $navButtons.Keys){$navButtons[$key].Add_Click({param($s,$e);foreach($k in $pages.Keys){$pages[$k].Visible=($k -eq $s.Tag)};foreach($k in $navButtons.Keys){$navButtons[$k].BackColor=if($k -eq $s.Tag){$c.AccentDark}else{$c.Panel2}}})}
# Layout is measured by WinForms: no absolute positioning or overlapping docks.
function New-Stack {
    $stack = New-Object System.Windows.Forms.TableLayoutPanel
    $stack.ColumnCount = 1
    $stack.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 100)) | Out-Null
    $stack.AutoSize = $true
    $stack.AutoSizeMode = 'GrowAndShrink'
    $stack.Dock = 'Top'
    $stack.Margin = [System.Windows.Forms.Padding]::new(0)
    return $stack
}
function Add-StackRow($stack, $control, [int]$gap = 12) {
    $row = $stack.RowCount
    $stack.RowCount++
    $stack.RowStyles.Add([System.Windows.Forms.RowStyle]::new('AutoSize')) | Out-Null
    $control.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, $gap)
    $stack.Controls.Add($control, 0, $row)
}
$form.SuspendLayout()
$form.AutoScaleMode = 'Font'
$form.AutoScaleDimensions = [System.Drawing.SizeF]::new(7, 17)
$form.ClientSize = [System.Drawing.Size]::new(1060, 780)
$form.MinimumSize = [System.Drawing.Size]::new(960, 740)
$shell.Margin = [System.Windows.Forms.Padding]::new(0)
$shell.ColumnStyles[0].Width = 224
$sidebar.Padding = [System.Windows.Forms.Padding]::new(20, 28, 20, 20)
$sideLayout = New-Stack
$sideLayout.Dock = 'Fill'
$sideLayout.AutoSize = $false
$sidebar.Controls.Add($sideLayout)
Add-StackRow $sideLayout $brand 5
$brand.Font = [System.Drawing.Font]::new('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
Add-StackRow $sideLayout $brand2 34
$nav.Dock = 'None'
$nav.AutoSize = $true
$nav.AutoSizeMode = 'GrowAndShrink'
$nav.Width = 184
Add-StackRow $sideLayout $nav 28
foreach ($b in $navButtons.Values) {
    $b.AutoSize = $false
    $b.Size = [System.Drawing.Size]::new(182, 48)
    $b.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, 8)
    $b.Padding = [System.Windows.Forms.Padding]::new(12, 0, 0, 0)
}
$navButtons.run.Text = '01   Забег'
$navButtons.items.Text = '02   Предметы'
$navButtons.travel.Text = '03   Перемещение'
Add-StackRow $sideLayout $hint 0
$hint.MaximumSize = [System.Drawing.Size]::new(180, 0)
$hint.Text = "SOLO RUN ONLY`n`nЗапусти одиночный забег`nс включённым модом.`n`nПосле отправки запроса`nсними паузу в игре."

$content.Padding = [System.Windows.Forms.Padding]::new(28, 26, 28, 22)
$mainLayout = New-Object System.Windows.Forms.TableLayoutPanel
$mainLayout.Dock = 'Fill'
$mainLayout.ColumnCount = 1
$mainLayout.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 100)) | Out-Null
$mainLayout.RowCount = 5
foreach ($height in @(48, 34, 76)) {
    $mainLayout.RowStyles.Add([System.Windows.Forms.RowStyle]::new('Absolute', $height)) | Out-Null
}
$mainLayout.RowStyles.Add([System.Windows.Forms.RowStyle]::new('Percent', 100)) | Out-Null
$mainLayout.RowStyles.Add([System.Windows.Forms.RowStyle]::new('Absolute', 48)) | Out-Null
$content.Controls.Add($mainLayout)
$title.Text = 'Пульт управления'
$title.Font = [System.Drawing.Font]::new('Segoe UI', 23, [System.Drawing.FontStyle]::Bold)
$mainLayout.Controls.Add($title, 0, 0)
$mainLayout.Controls.Add($subtitle, 0, 1)
$statusCard.Dock = 'Fill'
$statusCard.Margin = [System.Windows.Forms.Padding]::new(0, 4, 0, 18)
$mainLayout.Controls.Add($statusCard, 0, 2)
$statusLayout = New-Object System.Windows.Forms.TableLayoutPanel
$statusLayout.Dock = 'Fill'
$statusLayout.Padding = [System.Windows.Forms.Padding]::new(14, 8, 14, 8)
$statusLayout.ColumnCount = 2
$statusLayout.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Absolute', 26)) | Out-Null
$statusLayout.ColumnStyles.Add([System.Windows.Forms.ColumnStyle]::new('Percent', 100)) | Out-Null
$statusCard.Controls.Add($statusLayout)
$statusLayout.Controls.Add($statusDot, 0, 0)
$statusLayout.Controls.Add($status, 1, 0)
$status.AutoSize = $false
$status.Dock = 'Fill'
$status.TextAlign = 'MiddleLeft'
$statusDot.Anchor = 'Left'
$pageHost = New-Object System.Windows.Forms.Panel
$pageHost.Dock = 'Fill'
$pageHost.Margin = [System.Windows.Forms.Padding]::new(0)
$characterPage.Dock = 'Fill'; $characterPage.Margin = [System.Windows.Forms.Padding]::new(0); $pageHost.Controls.Add($characterPage)
$mainLayout.Controls.Add($pageHost, 0, 3)
foreach ($key in @('run','items','travel')) {
    $page = $pages[$key]
    $heading = $page.Controls[0]
    $description = $page.Controls[1]
    $page.Dock = 'Fill'
    $page.Margin = [System.Windows.Forms.Padding]::new(0)
    $pageHost.Controls.Add($page)
    $stack = New-Stack
    $stack.Padding = [System.Windows.Forms.Padding]::new(18)
    $stack.BackColor = $c.Panel
    $page.Controls.Add($stack)
    Add-StackRow $stack $heading 8
    $heading.Font = [System.Drawing.Font]::new('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
    Add-StackRow $stack $description 22
    if ($key -eq 'run') {
        $grid.AutoSize = $true
        $grid.Dock = 'Top'
        $grid.Height = 294
        $grid.RowStyles.Clear()
        for ($i = 0; $i -lt $fields.Count; $i++) {
            $grid.RowStyles.Add([System.Windows.Forms.RowStyle]::new('Absolute', 42)) | Out-Null
        }
        $grid.ColumnStyles[0].Width = 68
        $grid.ColumnStyles[1].Width = 32
        foreach ($input in $inputs.Values) {
            $input.Dock = 'None'
            $input.Anchor = 'Left, Right'
            $input.Font = [System.Drawing.Font]::new('Segoe UI', 11)
            $input.Margin = [System.Windows.Forms.Padding]::new(8, 6, 0, 6)
        }
        Add-StackRow $stack $grid 16
        Add-StackRow $stack $includeItem 16
        Add-StackRow $stack $apply 0
    } elseif ($key -eq 'items') {
        Add-StackRow $stack $tier 14
        Add-StackRow $stack $loadCatalog 18
        $itemPicker.DisplayMember = 'Name'
        $itemPicker.Dock = 'Top'
        Add-StackRow $stack $itemPicker 20
        Add-StackRow $stack $useItem 0
    } else {
        $destination.Dock = 'Top'
        Add-StackRow $stack $destination 20
        Add-StackRow $stack $teleport 0
    }
}
$characterStack = New-Stack; $characterStack.Padding = [System.Windows.Forms.Padding]::new(18); $characterStack.BackColor = $c.Panel; $characterPage.Controls.Add($characterStack)
Add-StackRow $characterStack $characterHeader 8; Add-StackRow $characterStack $characterDescription 22; Add-StackRow $characterStack $loadCharacters 18; Add-StackRow $characterStack $characterPicker 20; Add-StackRow $characterStack $chooseCharacter 0
foreach ($button in @($apply, $loadCatalog, $useItem, $teleport, $browse, $loadCharacters, $chooseCharacter)) {
    $button.AutoSize = $true
    $button.MinimumSize = [System.Drawing.Size]::new(180, 42)
    $button.Font = [System.Drawing.Font]::new('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
}
$browse.Text = 'Выбрать папку игры'
$mainLayout.Controls.Add($browse, 0, 4)
$browse.Anchor = 'Left, Bottom'
$characterNav.Text = '04   Персонажи'
$characterHeader.Text = 'Персонажи текущего забега'
$characterDescription.Text = 'Смена персонажа не разблокирует его в меню игры. Стартовые предметы не выдаются.'
$characterDescription.MaximumSize = [System.Drawing.Size]::new(520, 0)
$chooseCharacter.Text = 'СМЕНИТЬ ПЕРСОНАЖА'
$loadCharacters.Text = 'Альтернативные версии (Tainted)'
Add-StackRow $characterStack $homeButton 8
Add-StackRow $characterStack $keyButton 8
$characterPicker.Dock = 'Top'
$form.ResumeLayout($true)
$form.Add_FormClosed({$timer.Dispose()})
if ($env:PT_LAYOUT_CHECK -eq '1') {
    $form.Show()
    [System.Windows.Forms.Application]::DoEvents()
    foreach ($size in @(@(1060,780), @(960,740), @(1280,900))) {
        $form.ClientSize = [System.Drawing.Size]::new($size[0], $size[1])
        $form.PerformLayout()
        [System.Windows.Forms.Application]::DoEvents()
        if ($brand.Bounds.IntersectsWith($nav.Bounds)) { throw 'Sidebar overlap' }
        Write-Output ('Layout OK: {0}x{1}; page={2}; grid={3}' -f $size[0], $size[1], $pageHost.Size, $grid.Size)
    }
    $form.Close()
} else { [void]$form.ShowDialog() }
