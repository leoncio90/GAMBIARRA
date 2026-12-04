<#
.SYNOPSIS
    Valida arquivos de BIOS/firmware do RomM + EmulatorJS em Z:\RomM\library\bios.
.DESCRIPTION
    Verifica existencia, case-sensitivity (exigido pelo container Linux), tamanho em bytes,
    cabecalho WAD (prboom.wad) e hashes MD5/SHA-1 oficiais (Libretro / FBNeo).
    Suporta arquivos soltos ou .zip planos em psx/nds e inspeciona o conteudo de neogeo.zip.
#>
[CmdletBinding()]
param(
    [string]$BiosRoot = "Z:\RomM\library\bios"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-BytesMetrics {
    param([byte[]]$Bytes)

    $md5 = [System.Security.Cryptography.MD5]::Create()
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try {
        $md5Hash = ([System.BitConverter]::ToString($md5.ComputeHash($Bytes)) -replace "-", "").ToLowerInvariant()
        $sha1Hash = ([System.BitConverter]::ToString($sha1.ComputeHash($Bytes)) -replace "-", "").ToLowerInvariant()
    }
    finally {
        $md5.Dispose()
        $sha1.Dispose()
    }

    $header = ""
    if ($Bytes.Length -ge 4) {
        $header = [System.Text.Encoding]::ASCII.GetString($Bytes, 0, 4)
    }

    return [PSCustomObject]@{
        Length = $Bytes.Length
        MD5    = $md5Hash
        SHA1   = $sha1Hash
        Header = $header
    }
}

function Read-ZipEntryBytes {
    param([System.IO.Compression.ZipArchiveEntry]$Entry)

    $stream = $Entry.Open()
    $ms = New-Object System.IO.MemoryStream
    try {
        $stream.CopyTo($ms)
        return $ms.ToArray()
    }
    finally {
        $ms.Dispose()
        $stream.Dispose()
    }
}

function Get-DirectoryInventory {
    param(
        [string]$DirPath,
        [bool]$InspectFlatZips = $false
    )

    $items = New-Object System.Collections.Generic.List[object]
    $warnings = New-Object System.Collections.Generic.List[string]

    if (-not (Test-Path -LiteralPath $DirPath -PathType Container)) {
        return [PSCustomObject]@{
            Exists   = $false
            Items    = $items
            Warnings = $warnings
        }
    }

    $files = Get-ChildItem -LiteralPath $DirPath -File
    foreach ($f in $files) {
        $items.Add([PSCustomObject]@{
            Name     = $f.Name
            Source   = "solto"
            FullPath = $f.FullName
            Bytes    = $null
        })

        if ($InspectFlatZips -and $f.Extension -ieq ".zip") {
            $zip = $null
            try {
                $zip = [System.IO.Compression.ZipFile]::OpenRead($f.FullName)
                $hasNested = $false
                foreach ($entry in $zip.Entries) {
                    if ([string]::IsNullOrEmpty($entry.Name)) {
                        $hasNested = $true
                        continue
                    }
                    if ($entry.FullName.Contains("/") -or $entry.FullName.Contains("\")) {
                        $hasNested = $true
                        continue
                    }
                    if ($entry.Length -gt 16MB) {
                        $warnings.Add("Entrada '$($entry.FullName)' em $($f.Name) excede 16 MB e foi ignorada.")
                        continue
                    }
                    $items.Add([PSCustomObject]@{
                        Name     = $entry.Name
                        Source   = "zip:$($f.Name)"
                        FullPath = $f.FullName
                        Bytes    = (Read-ZipEntryBytes -Entry $entry)
                    })
                }
                if ($hasNested) {
                    $warnings.Add("Arquivo '$($f.Name)' contem subpastas internas; o EmulatorJS exige arquivos na raiz de um .zip plano.")
                }
            }
            catch {
                $warnings.Add("Falha ao ler '$($f.Name)': $($_.Exception.Message)")
            }
            finally {
                if ($null -ne $zip) { $zip.Dispose() }
            }
        }
    }

    return [PSCustomObject]@{
        Exists   = $true
        Items    = $items
        Warnings = $warnings
    }
}

function Get-ItemBytes {
    param([object]$Item)
    if ($null -ne $Item.Bytes) {
        return $Item.Bytes
    }
    return [System.IO.File]::ReadAllBytes($Item.FullPath)
}

function Test-BiosSpec {
    param(
        [object]$Inventory,
        [hashtable]$Spec
    )

    if (-not $Inventory.Exists) {
        return [PSCustomObject]@{
            Plataforma      = $Spec.Platform
            Arquivo         = $Spec.Name
            Obrigatoriedade = $Spec.Requirement
            Status          = "FALTANDO"
            Detalhe         = "Pasta $($Spec.Platform)\ nao encontrada"
            Source          = $null
        }
    }

    $exactMatches = @($Inventory.Items | Where-Object { $_.Name -ceq $Spec.Name })
    if ($exactMatches.Count -eq 0) {
        $ciMatches = @($Inventory.Items | Where-Object { $_.Name -ieq $Spec.Name })
        if ($ciMatches.Count -gt 0) {
            $first = $ciMatches[0]
            return [PSCustomObject]@{
                Plataforma      = $Spec.Platform
                Arquivo         = $Spec.Name
                Obrigatoriedade = $Spec.Requirement
                Status          = "CASE_ERRADO"
                Detalhe         = "Encontrado '$($first.Name)' [$($first.Source)]; renomeie para '$($Spec.Name)'"
                Source          = $first.Source
            }
        }

        return [PSCustomObject]@{
            Plataforma      = $Spec.Platform
            Arquivo         = $Spec.Name
            Obrigatoriedade = $Spec.Requirement
            Status          = "FALTANDO"
            Detalhe         = "Esperado em $($Spec.Platform)\$($Spec.Name)"
            Source          = $null
        }
    }

    $lastFailure = $null
    foreach ($cand in $exactMatches) {
        $bytes = Get-ItemBytes -Item $cand
        $m = Get-BytesMetrics -Bytes $bytes

        if ($Spec.AllowedSizes -notcontains $m.Length) {
            $lastFailure = "Tamanho $($m.Length) B != esperado ($($Spec.AllowedSizes -join '/') B) [$($cand.Source)]"
            continue
        }

        if ($Spec.ContainsKey("RequireWadHeader") -and $Spec.RequireWadHeader) {
            if (@("PWAD", "IWAD") -cnotcontains $m.Header) {
                $lastFailure = "Cabecalho '$($m.Header)' invalido (esperado PWAD/IWAD) [$($cand.Source)]"
                continue
            }
        }

        if ($Spec.ContainsKey("PreferredMD5")) {
            if ($Spec.PreferredMD5 -contains $m.MD5) {
                return [PSCustomObject]@{
                    Plataforma      = $Spec.Platform
                    Arquivo         = $Spec.Name
                    Obrigatoriedade = $Spec.Requirement
                    Status          = "OK"
                    Detalhe         = "$($m.Length) B | MD5 $($m.MD5) [$($cand.Source)]"
                    Source          = $cand.Source
                }
            }
            return [PSCustomObject]@{
                Plataforma      = $Spec.Platform
                Arquivo         = $Spec.Name
                Obrigatoriedade = $Spec.Requirement
                Status          = "OK (revisao alternativa)"
                Detalhe         = "$($m.Length) B | MD5 $($m.MD5) (tamanho valido) [$($cand.Source)]"
                Source          = $cand.Source
            }
        }

        $md5Ok = ($Spec.AllowedMD5.Count -eq 0) -or ($Spec.AllowedMD5 -contains $m.MD5)
        $sha1Ok = (-not $Spec.ContainsKey("AllowedSHA1")) -or ($Spec.AllowedSHA1.Count -eq 0) -or ($Spec.AllowedSHA1 -contains $m.SHA1)

        if ($md5Ok -and $sha1Ok) {
            return [PSCustomObject]@{
                Plataforma      = $Spec.Platform
                Arquivo         = $Spec.Name
                Obrigatoriedade = $Spec.Requirement
                Status          = "OK"
                Detalhe         = "$($m.Length) B | MD5 $($m.MD5) [$($cand.Source)]"
                Source          = $cand.Source
            }
        }

        if ($Spec.ContainsKey("OpenSourceMD5") -and ($Spec.OpenSourceMD5 -contains $m.MD5)) {
            return [PSCustomObject]@{
                Plataforma      = $Spec.Platform
                Arquivo         = $Spec.Name
                Obrigatoriedade = $Spec.Requirement
                Status          = "OK (open-source)"
                Detalhe         = "$($m.Length) B | MD5 $($m.MD5) [$($cand.Source)]"
                Source          = $cand.Source
            }
        }

        $lastFailure = "Hash divergente: MD5=$($m.MD5) SHA1=$($m.SHA1) (esperado MD5: $($Spec.AllowedMD5 -join ' ou ')) [$($cand.Source)]"
    }

    return [PSCustomObject]@{
        Plataforma      = $Spec.Platform
        Arquivo         = $Spec.Name
        Obrigatoriedade = $Spec.Requirement
        Status          = "INVALIDO"
        Detalhe         = $lastFailure
        Source          = $exactMatches[0].Source
    }
}

$biosSpecs = @(
    # PSX (PCSX ReARMed / Beetle PSX)
    @{
        Platform     = "psx"
        Name         = "scph5501.bin"
        Requirement  = "Obrigatorio"
        AllowedSizes = @(524288)
        AllowedMD5   = @("490f666e1afb15b7362b406ed1cea246")
        AllowedSHA1  = @("0555c6fae8906f3f09baf5988f00e55f88e9f30b")
    },
    @{
        Platform     = "psx"
        Name         = "scph5500.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(524288)
        AllowedMD5   = @("8dd7d5296a650fac7319bce665a6a53c")
        AllowedSHA1  = @("b05def971d8ec59f346f2d9ac21fb742e3eb6917")
    },
    @{
        Platform     = "psx"
        Name         = "scph5502.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(524288)
        AllowedMD5   = @("32736f17079d0b2b7024407c39bd3050")
        AllowedSHA1  = @("f6bc2d1f5eb6593de7d089c425ac681d6fffd3f0")
    },
    @{
        Platform     = "psx"
        Name         = "scph1001.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(524288)
        AllowedMD5   = @("924e392ed05558ffdb115408c263dccf")
        AllowedSHA1  = @("10155d8d6e6e832d6ea66db9bc098321fb5e8ebf")
    },
    # Saturn (Yabause / Beetle Saturn)
    @{
        Platform     = "saturn"
        Name         = "saturn_bios.bin"
        Requirement  = "Recomendado"
        AllowedSizes = @(524288)
        AllowedMD5   = @(
            "af5828fdff51384f99b3c4926be27762",
            "3240872c70984b6cbfda1586cab68dbe",
            "85ec9ca47d8f6807718151cbcca8b964"
        )
    },
    @{
        Platform     = "saturn"
        Name         = "mpr-17933.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(524288)
        AllowedMD5   = @("3240872c70984b6cbfda1586cab68dbe")
    },
    @{
        Platform     = "saturn"
        Name         = "sega_101.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(524288)
        AllowedMD5   = @("85ec9ca47d8f6807718151cbcca8b964")
    },
    # NDS (melonDS)
    @{
        Platform     = "nds"
        Name         = "bios7.bin"
        Requirement  = "Obrigatorio"
        AllowedSizes = @(16384)
        AllowedMD5   = @("df692a80a5b1bc90728bc3dfc76cd948")
    },
    @{
        Platform     = "nds"
        Name         = "bios9.bin"
        Requirement  = "Obrigatorio"
        AllowedSizes = @(4096)
        AllowedMD5   = @("a392174eb3e572fed6447e956bde4b25")
    },
    @{
        Platform     = "nds"
        Name         = "firmware.bin"
        Requirement  = "Obrigatorio"
        AllowedSizes = @(131072, 262144, 524288)
        PreferredMD5 = @("145eaef5bd3037cbc247c213bb3da1b3")
    },
    # Doom (PrBoom)
    @{
        Platform         = "doom"
        Name             = "prboom.wad"
        Requirement      = "Obrigatorio"
        AllowedSizes     = @(143312)
        AllowedMD5       = @("72ae1b47820fcc93cc0df9c428d0face")
        AllowedSHA1      = @("5f4aed208301449c2e9514edfd325fe9dead76fa")
        RequireWadHeader = $true
    },
    # GBA (mGBA)
    @{
        Platform      = "gba"
        Name          = "gba_bios.bin"
        Requirement   = "Opcional"
        AllowedSizes  = @(16384)
        AllowedMD5    = @("a860e8c0b6d573d191e4ec7db1b1e4f6")
        OpenSourceMD5 = @("fea08fc8fab9c54e04104b41b4558ab4")
    },
    # GBC / GB (Gambatte / mGBA)
    @{
        Platform     = "gbc"
        Name         = "gbc_bios.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(2048)
        AllowedMD5   = @("dbfce9db9deaa2567f6a84fde55f9680")
    },
    @{
        Platform     = "gbc"
        Name         = "gb_bios.bin"
        Requirement  = "Opcional"
        AllowedSizes = @(256)
        AllowedMD5   = @("32fbbd84168d3482956eb3c5051637f5")
    }
)

$neoGeoInternalSpecs = @(
    @{
        Platform     = "neogeomvs"
        Name         = "sfix.sfix"
        Requirement  = "Obrigatorio (interno)"
        AllowedSizes = @(131072)
        AllowedMD5   = @("aa2b5d0eae4158ffc0d7d63481c7830b")
        AllowedSHA1  = @("fd4a618cdcdbf849374f0a50dd8efe9dbab706c3")
    },
    @{
        Platform     = "neogeomvs"
        Name         = "sm1.sm1"
        Requirement  = "Obrigatorio (interno)"
        AllowedSizes = @(131072)
        AllowedMD5   = @("8c26241f9f5beb3a55c8d6ab638d250e")
        AllowedSHA1  = @("42f9d7ddd6c0931fd64226a60dc73602b2819dcf")
    },
    @{
        Platform     = "neogeomvs"
        Name         = "000-lo.lo"
        Requirement  = "Obrigatorio (interno)"
        AllowedSizes = @(131072)
        AllowedMD5   = @("fc7599f3f871578fe9a0453662d1c966")
        AllowedSHA1  = @("5992277debadeb64d1c1c64b0a92d9293eaf7e4a")
    },
    @{
        Platform     = "neogeomvs"
        Name         = "sp-s2.sp1"
        Requirement  = "Obrigatorio (sp-s2 ou sp-s3)"
        AllowedSizes = @(131072)
        AllowedMD5   = @("2968f59f44bf328639aa79391aeeeab4")
        AllowedSHA1  = @("4f5ed7105b7128794654ce82b51723e16e389543")
    },
    @{
        Platform     = "neogeomvs"
        Name         = "sp-s3.sp1"
        Requirement  = "Obrigatorio (sp-s2 ou sp-s3)"
        AllowedSizes = @(131072)
        AllowedMD5   = @("ff453315c5ddacc0f3bf4ca994c13adc")
        AllowedSHA1  = @("720a3e20d26818632aedf2c2fd16c54f213543e1")
    }
)

if (-not (Test-Path -LiteralPath $BiosRoot -PathType Container)) {
    Write-Error "Diretorio raiz de BIOS nao encontrado: $BiosRoot"
    exit 1
}

$inventories = @{}
$allWarnings = New-Object System.Collections.Generic.List[string]
foreach ($plat in @("psx", "saturn", "nds", "doom", "gba", "gbc")) {
    $inspectZip = $plat -in @("psx", "nds")
    $inv = Get-DirectoryInventory -DirPath (Join-Path $BiosRoot $plat) -InspectFlatZips:$inspectZip
    $inventories[$plat] = $inv
    foreach ($w in $inv.Warnings) {
        $allWarnings.Add("[$plat] $w")
    }
}

$results = New-Object System.Collections.Generic.List[object]
foreach ($spec in $biosSpecs) {
    $res = Test-BiosSpec -Inventory $inventories[$spec.Platform] -Spec $spec
    $results.Add($res)
}

# Aviso especifico de NDS: arquivos soltos sem .zip plano
$ndsResults = @($results | Where-Object { $_.Plataforma -eq "nds" -and $_.Status -like "OK*" })
if ($ndsResults.Count -gt 0 -and ($ndsResults | Where-Object { $_.Source -eq "solto" }).Count -gt 0) {
    $zipProvidedCount = @($ndsResults | Where-Object { $_.Source -like "zip:*" }).Count
    if ($zipProvidedCount -lt 3) {
        $allWarnings.Add("[nds] Arquivos encontrados soltos em bios\nds\. Para o EmulatorJS no RomM, empacote bios7.bin, bios9.bin e firmware.bin na raiz de um unico .zip plano (ex.: nds_bios.zip).")
    }
}

# Validacao especifica de neogeomvs\neogeo.zip
$neoDir = Join-Path $BiosRoot "neogeomvs"
$neoInv = Get-DirectoryInventory -DirPath $neoDir -InspectFlatZips:$false
$neoExact = @($neoInv.Items | Where-Object { $_.Name -ceq "neogeo.zip" })
$neoCI = @($neoInv.Items | Where-Object { $_.Name -ieq "neogeo.zip" })

if (-not $neoInv.Exists) {
    $results.Add([PSCustomObject]@{
        Plataforma      = "neogeomvs"
        Arquivo         = "neogeo.zip"
        Obrigatoriedade = "Obrigatorio"
        Status          = "FALTANDO"
        Detalhe         = "Pasta neogeomvs\ nao encontrada"
        Source          = $null
    })
}
elseif ($neoExact.Count -eq 0 -and $neoCI.Count -gt 0) {
    $results.Add([PSCustomObject]@{
        Plataforma      = "neogeomvs"
        Arquivo         = "neogeo.zip"
        Obrigatoriedade = "Obrigatorio"
        Status          = "CASE_ERRADO"
        Detalhe         = "Encontrado '$($neoCI[0].Name)'; renomeie para 'neogeo.zip'"
        Source          = "solto"
    })
}
elseif ($neoExact.Count -eq 0) {
    $results.Add([PSCustomObject]@{
        Plataforma      = "neogeomvs"
        Arquivo         = "neogeo.zip"
        Obrigatoriedade = "Obrigatorio"
        Status          = "FALTANDO"
        Detalhe         = "Esperado em neogeomvs\neogeo.zip"
        Source          = $null
    })
}
else {
    $neoZipPath = $neoExact[0].FullPath
    $neoInternalInv = Get-DirectoryInventory -DirPath $neoDir -InspectFlatZips:$true
    foreach ($w in $neoInternalInv.Warnings) {
        $allWarnings.Add("[neogeomvs] $w")
    }
    # Filtra apenas entradas vindas de neogeo.zip
    $zipOnlyItems = New-Object System.Collections.Generic.List[object]
    foreach ($it in $neoInternalInv.Items) {
        if ($it.Source -eq "zip:neogeo.zip") {
            $zipOnlyItems.Add($it)
        }
    }
    $neoZipInv = [PSCustomObject]@{
        Exists   = $true
        Items    = $zipOnlyItems
        Warnings = $neoInternalInv.Warnings
    }

    $internalResults = @{}
    foreach ($ns in $neoGeoInternalSpecs) {
        $ir = Test-BiosSpec -Inventory $neoZipInv -Spec $ns
        $internalResults[$ns.Name] = $ir
    }

    $coreRequiredOk = (
        $internalResults["sfix.sfix"].Status -eq "OK" -and
        $internalResults["sm1.sm1"].Status -eq "OK" -and
        $internalResults["000-lo.lo"].Status -eq "OK"
    )
    $spOk = (
        $internalResults["sp-s2.sp1"].Status -eq "OK" -or
        $internalResults["sp-s3.sp1"].Status -eq "OK"
    )
    $badInternals = @($internalResults.Values | Where-Object { $_.Status -in @("INVALIDO", "CASE_ERRADO") })

    if ($coreRequiredOk -and $spOk -and $badInternals.Count -eq 0) {
        $spList = @("sp-s2.sp1", "sp-s3.sp1" | Where-Object { $internalResults[$_].Status -eq "OK" }) -join "+"
        $results.Add([PSCustomObject]@{
            Plataforma      = "neogeomvs"
            Arquivo         = "neogeo.zip"
            Obrigatoriedade = "Obrigatorio"
            Status          = "OK"
            Detalhe         = "$((Get-Item -LiteralPath $neoZipPath).Length) B | sfix+sm1+000-lo+$spList validos"
            Source          = "solto"
        })
    }
    else {
        $missingCore = @("sfix.sfix", "sm1.sm1", "000-lo.lo" | Where-Object { $internalResults[$_].Status -ne "OK" })
        if (-not $spOk) { $missingCore += "sp-s2.sp1/sp-s3.sp1" }
        $badNames = @($badInternals | ForEach-Object { "$($_.Arquivo) ($($_.Status))" })
        $parts = @()
        if ($missingCore.Count -gt 0) { $parts += "faltando/invalido: $($missingCore -join ', ')" }
        if ($badNames.Count -gt 0) { $parts += "problemas: $($badNames -join ', ')" }
        $results.Add([PSCustomObject]@{
            Plataforma      = "neogeomvs"
            Arquivo         = "neogeo.zip"
            Obrigatoriedade = "Obrigatorio"
            Status          = "INVALIDO"
            Detalhe         = ($parts -join " | ")
            Source          = "solto"
        })
    }

    foreach ($ns in $neoGeoInternalSpecs) {
        $results.Add($internalResults[$ns.Name])
    }
}

Write-Output ""
Write-Output "=== VALIDACAO DE BIOS ROMM ($BiosRoot) ==="
$results | Select-Object Plataforma, Arquivo, Obrigatoriedade, Status, Detalhe | Format-Table -AutoSize

if ($allWarnings.Count -gt 0) {
    Write-Output "=== AVISOS ==="
    foreach ($w in $allWarnings) {
        Write-Output "AVISO: $w"
    }
    Write-Output ""
}

$okCount = @($results | Where-Object { $_.Status -like "OK*" }).Count
$missingReqCount = @($results | Where-Object { $_.Obrigatoriedade -eq "Obrigatorio" -and $_.Status -eq "FALTANDO" }).Count
$invalidCount = @($results | Where-Object { $_.Status -in @("INVALIDO", "CASE_ERRADO") }).Count

Write-Output "Resumo: OK=$okCount | Faltando obrigatorios=$missingReqCount | Invalidos=$invalidCount"
