$dir = 'd:\Trae-CN\default\learn-loop\src\main\resources\db\migration'
$map = @{
  '58'='76'; '59'='77'; '60'='78'; '61'='79'; '62'='80'; '63'='81'; '64'='82'
  '319'='1501'; '320'='1502'; '321'='1503'; '322'='1504'; '323'='1505'; '324'='1506'; '325'='1507'
  '326'='1508'; '327'='1509'; '328'='1510'; '329'='1511'; '330'='1512'; '331'='1513'; '332'='1514'; '333'='1515'
  '334'='1516'; '335'='1517'; '336'='1518'; '337'='1519'; '338'='1520'; '339'='1521'
  '340'='1522'; '341'='1523'; '342'='1524'; '343'='1525'; '344'='1526'; '345'='1527'
  '346'='1528'; '347'='1529'; '348'='1530'; '349'='1531'; '350'='1532'; '351'='1533'; '352'='1534'
  '353'='1535'; '354'='1536'; '355'='1537'; '356'='1538'; '357'='1539'; '358'='1540'
  '359'='1541'; '360'='1542'; '361'='1543'; '362'='1544'; '363'='1545'; '364'='1546'; '365'='1547'; '366'='1548'; '367'='1549'; '368'='1550'; '369'='1551'
  '370'='1552'; '371'='1553'; '372'='1554'; '373'='1555'; '374'='1556'; '375'='1557'; '376'='1558'
}
$files = Get-ChildItem $dir -Filter 'V*.sql' | Where-Object { $_.Name -match '^V(19|20|21|22|23|24|25|26|27|28|29|30|31)__' } | Sort-Object Name
$utf8Strict = [System.Text.UTF8Encoding]::new($false, $true)
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
Write-Output "Target files: $($files.Count)"
foreach ($f in $files) {
  $c = [System.IO.File]::ReadAllText($f.FullName, $utf8Strict)
  $orig = $c
  foreach ($k in ($map.Keys | Sort-Object Length -Descending)) {
    $c = $c -replace ('\b' + $k + '\b'), $map[$k]
  }
  if ($c -ne $orig) {
    [System.IO.File]::WriteAllText($f.FullName, $c, $utf8NoBom)
    Write-Output "UPDATED $($f.Name)"
  } else {
    Write-Output "UNCHANGED $($f.Name)"
  }
}
Write-Output 'ALL DONE'
