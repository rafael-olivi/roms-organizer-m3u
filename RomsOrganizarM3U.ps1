# Define o caminho principal das ROMs (Altere se necessário)
$romsDir = "C:\Emulation\roms"

# Verifica se a pasta base existe
if (-not (Test-Path $romsDir)) {
    Write-Host "A pasta $romsDir não foi encontrada. Verifique o caminho." -ForegroundColor Red
    Pause
    return
}

# Pega apenas as subpastas dentro do diretório principal (psx, saturn, etc.)
$consoleFolders = Get-ChildItem -Path $romsDir -Directory

foreach ($console in $consoleFolders) {
    # Busca arquivos que contenham "(Disc ...)" no nome (ignora pastas e arquivos .m3u)
    $discFiles = Get-ChildItem -Path $console.FullName -File | Where-Object {
        $_.Extension -ne ".m3u" -and $_.Name -match "^(.*?)\s*\(\s*Disc\s+[^)]+\)"
    }

    # Agrupa os arquivos encontrados pelos nomes base
    $groupedFiles = $discFiles | Group-Object {
        [regex]::Match($_.Name, "^(.*?)\s*\(\s*Disc\s+[^)]+\)").Groups[1].Value.Trim()
    }

    foreach ($group in $groupedFiles) {
        $baseName = $group.Name
        if ([string]::IsNullOrWhiteSpace($baseName)) { continue }

        # Subpasta normal do jogo (sem .m3u no nome da pasta)
        $subFolderPath = Join-Path -Path $console.FullName -ChildPath $baseName

        # Cria a subpasta do jogo se ela ainda não existir
        if (-not (Test-Path -Path $subFolderPath)) {
            New-Item -ItemType Directory -Path $subFolderPath | Out-Null
        }

        # Arquivo .m3u solto na raiz da pasta do console (ex.: psx\Final Fantasy VII.m3u)
        $m3uFilePath = Join-Path -Path $console.FullName -ChildPath "$baseName.m3u"

        # Remove o arquivo .m3u antigo caso o script seja rodado mais de uma vez
        if (Test-Path -Path $m3uFilePath) {
            Remove-Item -Path $m3uFilePath -Force
        }

        # Ordena os discos alfabeticamente para garantir a ordem (Disc 1, Disc 2, etc.)
        $sortedDiscs = $group.Group | Sort-Object Name

        foreach ($disc in $sortedDiscs) {
            # Move o arquivo de disco para dentro da subpasta do jogo
            $destinationPath = Join-Path -Path $subFolderPath -ChildPath $disc.Name
            Move-Item -Path $disc.FullName -Destination $destinationPath -Force

            # Escreve o caminho relativo com barra normal (/) no .m3u (UTF-8 sem BOM)
            $relativeEntry = "$baseName/$($disc.Name)"
            [System.IO.File]::AppendAllText($m3uFilePath, "$relativeEntry`n", [System.Text.UTF8Encoding]::new($false))
        }

        Write-Host "Organizado: $baseName -> $($sortedDiscs.Count) disco(s) em '$baseName\' + '$baseName.m3u'." -ForegroundColor Green
    }
}

Write-Host "`nProcesso concluído com sucesso!" -ForegroundColor Cyan
Pause