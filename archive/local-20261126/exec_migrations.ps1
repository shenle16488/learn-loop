$dir = 'd:\Trae-CN\default\learn-loop\src\main\resources\db\migration'
$files = Get-ChildItem $dir -Filter 'V*.sql' | Where-Object { $_.Name -match '^V(19|20|21|22|23|24|25|26|27|28|29|30|31)__' } | Sort-Object Name
Write-Output "Executing $($files.Count) migration files..."
$results = @()
foreach ($f in $files) {
  Write-Output "--- $($f.Name) ---"
  $sql = Get-Content $f.FullName -Raw -Encoding UTF8
  $sql | wsl -d Ubuntu-24.04 docker exec -i learn-loop-mysql mysql --default-character-set=utf8mb4 -N -B -ulearnloop -plearnloop123 learn_loop 2>&1 | Out-String
  if ($LASTEXITCODE -eq 0) {
    Write-Output "  OK"
    $results += [PSCustomObject]@{File=$f.Name; Status='OK'}
  } else {
    Write-Output "  FAIL (exit=$LASTEXITCODE)"
    $results += [PSCustomObject]@{File=$f.Name; Status="FAIL($LASTEXITCODE)"}
  }
}
Write-Output "`n=== Summary ==="
$results | Format-Table -AutoSize
