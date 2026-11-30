[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
# Revisar los codigos de salida de Docker de la misma forma en PowerShell 5 y 7.
$PSNativeCommandUseErrorActionPreference = $false

try {
    $docker = Get-Command docker -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $docker) {
        throw 'No se encontro Docker. Instala Docker Desktop y vuelve a intentarlo.'
    }

    Push-Location -LiteralPath $PSScriptRoot
    try {
        & $docker.Source compose up --build -d --wait
        if ($LASTEXITCODE -ne 0) {
            throw 'No se pudo iniciar MiniAula. Revisa la salida de Docker y comprueba que Docker Desktop este en ejecucion.'
        }

        $publishedPorts = @(& $docker.Source compose port web 80)
        if ($LASTEXITCODE -ne 0) {
            throw 'Los servicios se iniciaron, pero no se pudo consultar el puerto del frontend.'
        }

        $publishedAddress = $publishedPorts |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Select-Object -First 1
        $portMatch = [regex]::Match([string]$publishedAddress, ':(?<port>\d+)\s*$')
        if (-not $portMatch.Success) {
            throw 'El servicio web no tiene un puerto publicado reconocible. Revisa docker compose ps.'
        }
        $port = [int]$portMatch.Groups['port'].Value
        if ($port -lt 1 -or $port -gt 65535) {
            throw 'Docker devolvio un puerto del frontend no valido.'
        }

        Write-Host ''
        Write-Host ("MiniAula lista: http://localhost:{0}" -f $port) -ForegroundColor Green
    } finally {
        Pop-Location
    }
} catch {
    Write-Error -Message $_.Exception.Message -ErrorAction Continue
    exit 1
}
