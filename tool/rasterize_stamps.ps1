# assets/stamps/*.svg 를 Chrome 헤드리스로 PNG(296x400)로 바꾼다. Flutter는 SVG를 직접 못 그려서 PNG를 쓴다.
# 사용: powershell -File tool/rasterize_stamps.ps1
$chrome = @("C:\Program Files\Google\Chrome\Application\chrome.exe", "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$dir = Resolve-Path "tool/stamps_svg"
$tmp = Join-Path $env:TEMP "stamply-stamps"
New-Item -ItemType Directory -Force $tmp | Out-Null
Get-ChildItem $dir -Filter *.svg | ForEach-Object {
  $svg = Get-Content $_.FullName -Raw
  $html = "<html><body style='margin:0;background:transparent'><img src=""data:image/svg+xml;charset=utf-8,$([uri]::EscapeDataString($svg))"" style='width:296px;height:400px;display:block'></body></html>"
  $page = Join-Path $tmp ($_.BaseName + ".html")
  Set-Content -Path $page -Value $html -Encoding utf8
  $png = Join-Path (Resolve-Path "assets/stamps") ($_.BaseName + ".png")
  & $chrome --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 --window-size=296,400 "--screenshot=$png" "file:///$($page -replace '\\','/')" 2>$null | Out-Null
}
Get-ChildItem $dir -Filter *.png | Select-Object Name, Length
