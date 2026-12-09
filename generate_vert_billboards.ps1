Add-Type -AssemblyName System.Drawing

$outDir = "C:\Users\user\Documents\ne-trogat-tut-idet-project\demo\assets\textures\billboards"

function Create-GoogleGeminiVert {
    $bmp = New-Object System.Drawing.Bitmap(512, 1024)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $rect = New-Object System.Drawing.Rectangle(0, 0, 512, 1024)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(8, 14, 35),
        [System.Drawing.Color]::FromArgb(45, 12, 60),
        90.0
    )
    $g.FillRectangle($bgBrush, $rect)

    # Shimmering starburst / spark
    $penSpark = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 220, 255), 8)
    $g.DrawLine($penSpark, 256, 180, 256, 360)
    $g.DrawLine($penSpark, 166, 270, 346, 270)
    $penSparkDiag = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 180, 255), 5)
    $g.DrawLine($penSparkDiag, 196, 210, 316, 330)
    $g.DrawLine($penSparkDiag, 196, 330, 316, 210)

    # Center glow
    $bWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $g.FillEllipse($bWhite, 240, 254, 32, 32)

    # Google 4-color arcs
    $g.DrawArc((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(234, 67, 53), 16)), 206, 220, 100, 100, 180, 90)
    $g.DrawArc((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(66, 133, 244), 16)), 206, 220, 100, 100, 270, 90)
    $g.DrawArc((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(52, 168, 83), 16)), 206, 220, 100, 100, 0, 90)
    $g.DrawArc((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(251, 188, 5), 16)), 206, 220, 100, 100, 90, 90)

    # Typography
    $fBrand = New-Object System.Drawing.Font("Arial", 46, [System.Drawing.FontStyle]::Bold)
    $fTitle = New-Object System.Drawing.Font("Arial", 62, [System.Drawing.FontStyle]::Bold)
    $fSub = New-Object System.Drawing.Font("Arial", 28, [System.Drawing.FontStyle]::Regular)
    $fFooter = New-Object System.Drawing.Font("Arial", 24, [System.Drawing.FontStyle]::Bold)

    $bCyan = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(100, 220, 255))
    $bGray = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(190, 200, 220))

    $g.DrawString("Google", $fBrand, $bWhite, 175, 420)
    $g.DrawString("Gemini", $fTitle, $bCyan, 145, 490)
    $g.DrawString("Your AI assistant for", $fSub, $bGray, 120, 600)
    $g.DrawString("everything you do.", $fSub, $bGray, 140, 645)

    $g.DrawString("Try it on Pixel 9", $fFooter, $bWhite, 160, 820)
    $g.DrawString("times square • nyc", (New-Object System.Drawing.Font("Arial", 18, [System.Drawing.FontStyle]::Bold)), $bGray, 170, 930)

    $bmp.Save("$outDir\billboard_google_gemini_vert.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

function Create-CocaColaVert {
    $bmp = New-Object System.Drawing.Bitmap(512, 1024)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $rect = New-Object System.Drawing.Rectangle(0, 0, 512, 1024)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $rect,
        [System.Drawing.Color]::FromArgb(235, 20, 35),
        [System.Drawing.Color]::FromArgb(145, 8, 20),
        90.0
    )
    $g.FillRectangle($bgBrush, $rect)

    # Glass bottle silhouette
    $bottleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(60, 255, 255, 255))
    $g.FillEllipse($bottleBrush, 196, 260, 120, 480)
    $g.FillRectangle($bottleBrush, 226, 180, 60, 120)

    # Classic script
    $fLogo = New-Object System.Drawing.Font("Georgia", 60, [System.Drawing.FontStyle]::Bold)
    $fSlogan = New-Object System.Drawing.Font("Arial", 38, [System.Drawing.FontStyle]::Bold)
    $fTag = New-Object System.Drawing.Font("Arial", 22, [System.Drawing.FontStyle]::Bold)

    $bWhite = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $bGold = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 225, 120))

    $g.DrawString("Coca-Cola", $fLogo, $bWhite, 90, 80)
    $g.DrawString("Taste the", $fSlogan, $bWhite, 165, 780)
    $g.DrawString("Feeling.", $fSlogan, $bWhite, 185, 830)
    $g.DrawString("TIMES SQUARE NYC", $fTag, $bGold, 140, 930)

    $bmp.Save("$outDir\billboard_coca_cola_vert.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
}

Create-GoogleGeminiVert
Create-CocaColaVert
Write-Output "Vertical billboards created!"

