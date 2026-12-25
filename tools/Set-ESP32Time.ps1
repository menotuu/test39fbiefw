param(
    [string]$Port = ""
)

$ErrorActionPreference = "Stop"

# Select the ESP32-C6 USB Serial/JTAG COM port.
$ports = @([System.IO.Ports.SerialPort]::GetPortNames() | Sort-Object)
if ([string]::IsNullOrWhiteSpace($Port)) {
    if ($ports.Count -eq 1) {
        $Port = $ports[0]
    } else {
        if ($ports.Count -eq 0) {
            throw "Kein COM-Port gefunden. ESP32-C6 per USB anschliessen."
        }
        Write-Host "Verfuegbare COM-Ports:"
        for ($i = 0; $i -lt $ports.Count; $i++) {
            Write-Host "[$i] $($ports[$i])"
        }
        $choice = Read-Host "Nummer des ESP32-C6"
        $Port = $ports[[int]$choice]
    }
}

$serial = [System.IO.Ports.SerialPort]::new($Port, 115200, "None", 8, "One")
$serial.ReadTimeout = 100
$serial.WriteTimeout = 1000
$serial.DtrEnable = $false
$serial.RtsEnable = $false
$serial.NewLine = "`n"

try {
    $serial.Open()
    Write-Host "Verbunden mit $Port. Warte auf Firmware und sende PC-Zeit..."

    $deadline = [DateTime]::UtcNow.AddMinutes(2)
    $lastSend = [DateTime]::MinValue
    $received = ""

    while ([DateTime]::UtcNow -lt $deadline) {
        if (([DateTime]::UtcNow - $lastSend).TotalSeconds -ge 1) {
            # Fresh timestamp on every retry; UTC avoids timezone/DST ambiguity.
            $epochMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
            $serial.WriteLine("TIME:$epochMs")
            $lastSend = [DateTime]::UtcNow
        }

        try {
            $chunk = $serial.ReadExisting()
            if ($chunk) {
                $received += $chunk
                if ($received.Length -gt 8000) {
                    $received = $received.Substring($received.Length - 4000)
                }

                if ($received -match "USB_TIME_APPLIED") {
                    Write-Host "ERFOLG: PC-Zeit wurde in den DS3231 geschrieben und zurueckgelesen."
                    exit 0
                }
                if ($received -match "USB_TIME_IGNORED_NTP") {
                    Write-Host "ERFOLG: NTP war bereits synchronisiert; die genauere NTP-Zeit bleibt erhalten."
                    exit 0
                }
            }
        } catch {
            # Keep retrying while the USB console initializes.
        }
        Start-Sleep -Milliseconds 100
    }

    throw "Keine Bestaetigung vom ESP32 erhalten. USB-Kabel, COM-Port und Firmware pruefen."
}
finally {
    if ($serial.IsOpen) { $serial.Close() }
}
