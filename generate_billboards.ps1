Add-Type -AssemblyName System.Drawing

$outDir = "C:\Users\user\Documents\ne-trogat-tut-idet-project\demo\assets\textures\billboards"

function Create-GooglePixel {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Dark background with gradient
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(10, 14, 28),
        [System.Drawing.Color]::FromArgb(26, 12, 42),
        45.0
    )
    $g.FillRectangle($brush, $rect)

    # Glowing nebula circles
    $glowBrush1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 66, 133, 244))
    $g.FillEllipse($glowBrush1, 600, -50, 500, 500)
    $glowBrush2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 234, 67, 53))
    $g.FillEllipse($glowBrush2, 750, 150, 400, 400)

    # Google 4-color "G" Logo
    # Outer circle arcs
    $center = New-Object System.Drawing.PointF(110, 140)
    $r = 55
    $penBlue = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(66, 133, 244), 22)
    $penRed = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(234, 67, 53), 22)
    $penYellow = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(251, 188, 5), 22)
    $penGreen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(52, 168, 83), 22)

    $g.DrawArc($penRed, 55, 85, 110, 110, 180, 90)
    $g.DrawArc($penBlue, 55, 85, 110, 110, 270, 90)
    $g.DrawArc($penGreen, 55, 85, 110, 110, 0, 90)
    $g.DrawArc($penYellow, 55, 85, 110, 110, 90, 90)
    # Horizontal blue bar for "G"
    $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(66, 133, 244))), 110, 129, 58, 22)

    # Typography
    $fontBrand = New-Object System.Drawing.Font("Arial", 46, [System.Drawing.FontStyle]::Bold)
    $fontTitle = New-Object System.Drawing.Font("Arial", 56, [System.Drawing.FontStyle]::Bold)
    $fontSub = New-Object System.Drawing.Font("Arial", 26, [System.Drawing.FontStyle]::Regular)
    $fontTag = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Bold)

    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $brushGray = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(200, 210, 225))
    $brushCyan = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(100, 200, 255))

    $g.DrawString("Google", $fontBrand, $brushWhite, 195, 108)
    $g.DrawString("Pixel 9 Pro", $fontTitle, $brushWhite, 65, 230)
    $g.DrawString("Oh so Pro. Built for the Gemini era.", $fontSub, $brushCyan, 68, 315)
    $g.DrawString("Available on Google Store • Times Square NYC", $fontTag, $brushGray, 68, 410)

    # Smartphone Graphic on right side
    $phoneRect = New-Object System.Drawing.Rectangle(660, 60, 280, 420)
    $phonePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 190, 205), 6)
    $phoneBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(18, 22, 34))
    $g.FillRectangle($phoneBrush, $phoneRect)
    $g.DrawRectangle($phonePen, $phoneRect)

    # Camera visor on phone
    $visorRect = New-Object System.Drawing.Rectangle(680, 110, 240, 50)
    $visorBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(35, 40, 50))
    $g.FillRectangle($visorBrush, $visorRect)
    # Lenses
    $lensBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(10, 12, 16))
    $g.FillEllipse($lensBrush, 700, 120, 30, 30)
    $g.FillEllipse($lensBrush, 750, 120, 30, 30)
    $g.FillEllipse($lensBrush, 800, 120, 30, 30)

    # Screen gradient inside phone
    $screenRect = New-Object System.Drawing.Rectangle(675, 190, 250, 270)
    $screenGrad = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $screenRect,
        [System.Drawing.Color]::FromArgb(66, 133, 244),
        [System.Drawing.Color]::FromArgb(234, 67, 53),
        60.0
    )
    $g.FillRectangle($screenGrad, $screenRect)
    $fontPhone = New-Object System.Drawing.Font("Arial", 20, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("Gemini Live", $fontPhone, $brushWhite, 720, 300)

    $bmp.Save("$outDir\billboard_google_pixel.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-GoogleSearch {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Obsidian glass background
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(15, 17, 21))
    $g.FillRectangle($bgBrush, $rect)

    # Subtle ambient border
    $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(45, 50, 60), 4)
    $g.DrawRectangle($borderPen, 10, 10, 1004, 492)

    # Google Letters in classic colors
    $fontGoogle = New-Object System.Drawing.Font("Arial", 88, [System.Drawing.FontStyle]::Bold)
    $bBlue = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(66, 133, 244))
    $bRed = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(234, 67, 53))
    $bYellow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(251, 188, 5))
    $bGreen = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(52, 168, 83))

    $startX = 280
    $y = 60
    $g.DrawString("G", $fontGoogle, $bBlue, $startX, $y)
    $g.DrawString("o", $fontGoogle, $bRed, ($startX + 85), $y)
    $g.DrawString("o", $fontGoogle, $bYellow, ($startX + 155), $y)
    $g.DrawString("g", $fontGoogle, $bBlue, ($startX + 225), $y)
    $g.DrawString("l", $fontGoogle, $bGreen, ($startX + 295), $y)
    $g.DrawString("e", $fontGoogle, $bRed, ($startX + 335), $y)

    # Rounded Search Bar
    $searchRect = New-Object System.Drawing.Rectangle(120, 210, 784, 86)
    $searchBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(35, 38, 46))
    $searchPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(90, 95, 110), 3)

    # Draw rounded rectangle manually
    $g.FillEllipse($searchBrush, 120, 210, 86, 86)
    $g.FillEllipse($searchBrush, 818, 210, 86, 86)
    $g.FillRectangle($searchBrush, 163, 210, 698, 86)
    $g.DrawArc($searchPen, 120, 210, 86, 86, 90, 180)
    $g.DrawArc($searchPen, 818, 210, 86, 86, 270, 180)
    $g.DrawLine($searchPen, 163, 210, 861, 210)
    $g.DrawLine($searchPen, 163, 296, 861, 296)

    # Search query text
    $fontQuery = New-Object System.Drawing.Font("Arial", 28, [System.Drawing.FontStyle]::Regular)
    $bQuery = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(235, 240, 250))
    $g.DrawString("What makes New York City magical?|", $fontQuery, $bQuery, 175, 235)

    # Slogan
    $fontTag = New-Object System.Drawing.Font("Arial", 40, [System.Drawing.FontStyle]::Bold)
    $bWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $g.DrawString("Search on.", $fontTag, $bWhite, 395, 345)

    $fontFooter = New-Object System.Drawing.Font("Arial", 20, [System.Drawing.FontStyle]::Regular)
    $bSub = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(150, 160, 175))
    $g.DrawString("Google AI Overview • Real-time Answers", $fontFooter, $bSub, 320, 420)

    $bmp.Save("$outDir\billboard_google_search.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-CocaCola {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Vibrant Coke Red
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $brushBg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(220, 20, 35),
        [System.Drawing.Color]::FromArgb(160, 10, 25),
        90.0
    )
    $g.FillRectangle($brushBg, $rect)

    # Iconic White Dynamic Wave
    $wavePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 16)
    $points = @(
        [System.Drawing.PointF]::new(0, 360),
        [System.Drawing.PointF]::new(250, 280),
        [System.Drawing.PointF]::new(500, 380),
        [System.Drawing.PointF]::new(800, 260),
        [System.Drawing.PointF]::new(1024, 320)
    )
    $g.DrawCurve($wavePen, $points, 0.6)

    # Classic script typography
    $fontLogo = New-Object System.Drawing.Font("Georgia", 82, [System.Drawing.FontStyle]::Bold)
    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $g.DrawString("Coca-Cola", $fontLogo, $brushWhite, 250, 110)

    $fontSlogan = New-Object System.Drawing.Font("Arial", 42, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("Real Magic", $fontSlogan, $brushWhite, 380, 230)

    $fontTimesSq = New-Object System.Drawing.Font("Arial", 24, [System.Drawing.FontStyle]::Bold)
    $brushGold = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 220, 120))
    $g.DrawString("TIMES SQUARE • NEW YORK CITY • SINCE 1886", $fontTimesSq, $brushGold, 180, 420)

    $bmp.Save("$outDir\billboard_coca_cola.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-Nasdaq {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Dark blue tech grid background
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(4, 12, 28))
    $g.FillRectangle($bgBrush, $rect)

    # Grid lines
    $gridPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(15, 35, 75), 1)
    for ($x = 0; $x -lt 1024; $x += 40) { $g.DrawLine($gridPen, $x, 0, $x, 512) }
    for ($y = 0; $y -lt 512; $y += 40) { $g.DrawLine($gridPen, 0, $y, 1024, $y) }

    # Top Header
    $fontHeader = New-Object System.Drawing.Font("Arial", 48, [System.Drawing.FontStyle]::Bold)
    $brushCyan = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0, 210, 255))
    $g.DrawString("NASDAQ", $fontHeader, $brushCyan, 40, 30)

    $fontSub = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Bold)
    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $g.DrawString("MARKETSITE • TIMES SQUARE", $fontSub, $brushWhite, 280, 52)

    # Stock Ticker Rows
    $fontTicker = New-Object System.Drawing.Font("Courier New", 34, [System.Drawing.FontStyle]::Bold)
    $brushGreen = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40, 240, 100))
    $brushRed = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 60, 60))

    $g.DrawString("GOOGL  184.25  ▲ +3.42%  VOL 32.4M", $fontTicker, $brushGreen, 40, 130)
    $g.DrawString("AAPL   232.10  ▲ +1.85%  VOL 48.1M", $fontTicker, $brushGreen, 40, 195)
    $g.DrawString("NVDA   138.80  ▲ +4.65%  VOL 85.9M", $fontTicker, $brushGreen, 40, 260)
    $g.DrawString("MSFT   452.40  ▲ +2.10%  VOL 21.0M", $fontTicker, $brushGreen, 40, 325)
    $g.DrawString("TSLA   264.15  ▲ +5.20%  VOL 64.7M", $fontTicker, $brushGreen, 40, 390)

    # Bottom status bar
    $barRect = New-Object System.Drawing.Rectangle(0, 460, 1024, 52)
    $barBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0, 80, 160))
    $g.FillRectangle($barBrush, $barRect)
    $fontStatus = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Bold)
    $g.DrawString("MARKET OPEN • COMPOSITE 18,924.50 (+245.20 ▲)", $fontStatus, $brushWhite, 160, 472)

    $bmp.Save("$outDir\billboard_nasdaq.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-Broadway {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Deep theatrical burgundy & gold
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(45, 8, 16),
        [System.Drawing.Color]::FromArgb(15, 2, 6),
        90.0
    )
    $g.FillRectangle($bgBrush, $rect)

    # Golden theater lights border
    $goldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 215, 0), 4)
    $g.DrawRectangle($goldPen, 20, 20, 984, 472)

    # Bulb lights along border
    $bulbBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 240, 150))
    for ($bx = 35; $bx -lt 990; $bx += 35) {
        $g.FillEllipse($bulbBrush, $bx, 15, 10, 10)
        $g.FillEllipse($bulbBrush, $bx, 487, 10, 10)
    }

    $fontSuper = New-Object System.Drawing.Font("Arial", 26, [System.Drawing.FontStyle]::Bold)
    $fontMain = New-Object System.Drawing.Font("Georgia", 68, [System.Drawing.FontStyle]::Bold)
    $fontSub = New-Object System.Drawing.Font("Arial", 30, [System.Drawing.FontStyle]::Bold)
    $fontVenue = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Regular)

    $brushGold = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 215, 0))
    $brushWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)

    $g.DrawString("BROADWAY'S LANDMARK MUSICAL", $fontSuper, $brushGold, 250, 70)
    $g.DrawString("THE LION KING", $fontMain, $brushGold, 180, 140)
    $g.DrawString("CELEBRATING 25 GLORIOUS YEARS", $fontSub, $brushWhite, 210, 270)
    $g.DrawString("MINSKOFF THEATRE • 200 W 45TH ST, TIMES SQUARE", $fontVenue, $brushWhite, 195, 380)

    $bmp.Save("$outDir\billboard_broadway.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-Nike {
    $bmp = New-Object System.Drawing.Bitmap(1024, 512)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Pure black high-contrast
    $rect = New-Object System.Drawing.Rectangle(0, 0, 1024, 512)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(10, 10, 10))), $rect)

    # Huge White Swoosh Path
    $swooshPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $swooshPath.StartFigure()
    $swooshPath.AddBezier(
        [System.Drawing.PointF]::new(180, 280),
        [System.Drawing.PointF]::new(320, 360),
        [System.Drawing.PointF]::new(520, 290),
        [System.Drawing.PointF]::new(820, 120)
    )
    $swooshPath.AddBezier(
        [System.Drawing.PointF]::new(820, 120),
        [System.Drawing.PointF]::new(560, 250),
        [System.Drawing.PointF]::new(350, 310),
        [System.Drawing.PointF]::new(260, 240)
    )
    $swooshPath.CloseFigure()
    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)), $swooshPath)

    # Typography
    $fontMain = New-Object System.Drawing.Font("Arial", 74, [System.Drawing.FontStyle]::Bold)
    $fontSub = New-Object System.Drawing.Font("Arial", 28, [System.Drawing.FontStyle]::Bold)
    $bWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $bOrange = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 100, 20))

    $g.DrawString("JUST DO IT.", $fontMain, $bWhite, 260, 340)
    $g.DrawString("NEW YORK CITY • RUN THE STREETS", $fontSub, $bOrange, 220, 440)

    $bmp.Save("$outDir\billboard_nike.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

Write-Output "Generating billboards..."
Create-GooglePixel
Create-GoogleSearch
Create-CocaCola
Create-Nasdaq
Create-Broadway
Create-Nike
Write-Output "All 6 billboards generated successfully!"

