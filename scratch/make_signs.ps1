Add-Type -AssemblyName System.Drawing

function Create-KioskTexture([string]$path) {
    $bmp = New-Object System.Drawing.Bitmap 256, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit

    $g.Clear([System.Drawing.Color]::FromArgb(255, 18, 22, 28))

    $brushHeader = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 30, 36, 46))
    $g.FillRectangle($brushHeader, 0, 0, 256, 50)
    
    $fontLogo = New-Object System.Drawing.Font("Arial", 16, [System.Drawing.FontStyle]::Bold)
    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $g.DrawString("LinkNYC", $fontLogo, $brushWhite, 16.0, 12.0)

    $fontG = New-Object System.Drawing.Font("Arial", 32, [System.Drawing.FontStyle]::Bold)
    $brushBlue = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 66, 133, 244))
    $g.DrawString("G", $fontG, $brushBlue, 105.0, 70.0)

    $brushSearchBox = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 45, 52, 64))
    $penGlow = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 66, 133, 244), 2.0)
    $g.FillRectangle($brushSearchBox, 20, 135, 216, 45)
    $g.DrawRectangle($penGlow, 20, 135, 216, 45)

    $fontQuery = New-Object System.Drawing.Font("Arial", 10, [System.Drawing.FontStyle]::Regular)
    $brushGray = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 200, 210, 225))
    $g.DrawString("Explore Manhattan...", $fontQuery, $brushGray, 30.0, 150.0)

    $brushMapBg = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 34, 40, 52))
    $g.FillRectangle($brushMapBg, 20, 195, 216, 180)
    $penMapBorder = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 55, 65, 80), 1.0)
    $g.DrawRectangle($penMapBorder, 20, 195, 216, 180)

    $penRoad = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 80, 95, 115), 4.0)
    $g.DrawLine($penRoad, 40, 210, 40, 360)
    $g.DrawLine($penRoad, 120, 210, 120, 360)
    $g.DrawLine($penRoad, 200, 210, 200, 360)
    $g.DrawLine($penRoad, 25, 260, 230, 260)
    $g.DrawLine($penRoad, 25, 310, 230, 310)

    $brushPin = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 234, 67, 53))
    $g.FillEllipse($brushPin, 112, 252, 16, 16)

    $brushGeminiBg = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 20, 25, 38))
    $g.FillRectangle($brushGeminiBg, 20, 390, 216, 105)
    $fontGem = New-Object System.Drawing.Font("Arial", 14, [System.Drawing.FontStyle]::Bold)
    $brushGemText = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 120, 180, 255))
    $g.DrawString("Google Gemini", $fontGem, $brushGemText, 30.0, 402.0)
    $fontSub = New-Object System.Drawing.Font("Arial", 10, [System.Drawing.FontStyle]::Regular)
    $g.DrawString("Your AI Assistant", $fontSub, $brushWhite, 30.0, 430.0)
    $g.DrawString("Free NYC Gigabit Wi-Fi", $fontSub, $brushGray, 30.0, 458.0)

    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Created $path"
}

function Create-StreetSignsTexture([string]$path) {
    $bmp = New-Object System.Drawing.Bitmap 512, 256
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit

    $g.Clear([System.Drawing.Color]::FromArgb(255, 10, 10, 10))

    $nycGreen = [System.Drawing.Color]::FromArgb(255, 0, 95, 55)
    $brushGreen = New-Object System.Drawing.SolidBrush($nycGreen)
    $penWhite = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 3.0)
    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $fontSign = New-Object System.Drawing.Font("Arial", 28, [System.Drawing.FontStyle]::Bold)
    $fontSmall = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Bold)

    # Sign 1: 5th AVE
    $g.FillRectangle($brushGreen, 10, 10, 240, 100)
    $g.DrawRectangle($penWhite, 14, 14, 232, 92)
    $g.DrawString("5th AVE", $fontSign, $brushWhite, 45.0, 36.0)

    # Sign 2: BROADWAY
    $g.FillRectangle($brushGreen, 265, 10, 240, 100)
    $g.DrawRectangle($penWhite, 269, 14, 232, 92)
    $g.DrawString("BROADWAY", $fontSmall, $brushWhite, 280.0, 42.0)

    # Sign 3: W 42 ST
    $g.FillRectangle($brushGreen, 10, 130, 240, 100)
    $g.DrawRectangle($penWhite, 14, 134, 232, 92)
    $g.DrawString("W 42 ST", $fontSign, $brushWhite, 42.0, 156.0)

    # Sign 4: PARK AVE
    $g.FillRectangle($brushGreen, 265, 130, 240, 100)
    $g.DrawRectangle($penWhite, 269, 134, 232, 92)
    $g.DrawString("PARK AVE", $fontSign, $brushWhite, 280.0, 156.0)

    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Created $path"
}

function Create-BusDestTexture([string]$path) {
    $bmp = New-Object System.Drawing.Bitmap 512, 128
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::SingleBitPerPixelGridFit

    $g.Clear([System.Drawing.Color]::FromArgb(255, 8, 8, 8))

    $amber = [System.Drawing.Color]::FromArgb(255, 255, 175, 20)
    $brushAmber = New-Object System.Drawing.SolidBrush($amber)
    $fontLedBig = New-Object System.Drawing.Font("Lucida Console", 34, [System.Drawing.FontStyle]::Bold)
    $fontLedSmall = New-Object System.Drawing.Font("Lucida Console", 18, [System.Drawing.FontStyle]::Bold)

    $g.DrawString("M42", $fontLedBig, $brushAmber, 15.0, 34.0)
    $g.DrawString("TIMES SQ - CROSSTOWN", $fontLedSmall, $brushAmber, 135.0, 32.0)
    $g.DrawString("VIA 42ND STREET", $fontLedSmall, $brushAmber, 135.0, 68.0)

    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Created $path"
}

Create-KioskTexture "demo\assets\textures\billboards\kiosk_google_maps.png"
Create-StreetSignsTexture "demo\assets\textures\billboards\street_signs.png"
Create-BusDestTexture "demo\assets\textures\billboards\bus_dest_sign.png"

