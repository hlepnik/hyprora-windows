Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Hyprora Foreground Test Window'
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(180, 180)
$form.Size = New-Object System.Drawing.Size(760, 420)
$form.BackColor = [System.Drawing.Color]::FromArgb(236, 240, 248)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Foreground test window'
$title.Font = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)
$title.AutoSize = $true
$title.Location = New-Object System.Drawing.Point(30, 30)
$form.Controls.Add($title)

$hint = New-Object System.Windows.Forms.Label
$hint.Text = 'This window must keep focus while the Hyprora panel is clicked.'
$hint.Font = New-Object System.Drawing.Font('Segoe UI', 11)
$hint.AutoSize = $true
$hint.Location = New-Object System.Drawing.Point(32, 90)
$form.Controls.Add($hint)

$clicks = New-Object System.Windows.Forms.Label
$clicks.Text = 'Clicks received: 0'
$clicks.Font = New-Object System.Drawing.Font('Segoe UI', 11)
$clicks.AutoSize = $true
$clicks.Location = New-Object System.Drawing.Point(32, 130)
$form.Controls.Add($clicks)

$script:clickCount = 0
$form.Add_MouseDown({
    $script:clickCount++
    $clicks.Text = "Clicks received: $($script:clickCount)"
})

[void]$form.ShowDialog()
