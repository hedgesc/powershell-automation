<#
.SYNOPSIS
    Scaffolds a Clean Architecture .NET solution (Domain, Application, Infrastructure, Api, Tests).
.PARAMETER Name
    Solution name, used as the prefix for every project.
.PARAMETER Path
    Root folder that will contain the .slnx file, src and tests. Created if it doesn't exist.
    Defaults to the current folder.
.EXAMPLE
    .\New-CleanArchitectureSolution.ps1 PowerLab C:\Code\PowerLab
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidatePattern('^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*$')]
    [string]$Name,

    [Parameter(Position = 1)]
    [ValidateNotNullOrEmpty()]
    [string]$Path = '.'
)

$ErrorActionPreference = 'Stop'

function Invoke-DotNet {
    param([string[]]$Arguments)

    Write-Host "dotnet $($Arguments -join ' ')" -ForegroundColor Cyan
    & dotnet $Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed (exit code $LASTEXITCODE): dotnet $($Arguments -join ' ')"
    }
}

$domain         = "src/$Name.Domain"
$application    = "src/$Name.Application"
$infrastructure = "src/$Name.Infrastructure"
$api            = "src/$Name.Api"
$tests          = "tests/$Name.Tests"

$root = (New-Item -ItemType Directory -Path $Path -Force).FullName
Push-Location -LiteralPath $root
try {
    # Create the solution and projects
    Invoke-DotNet @('new', 'sln', '-n', $Name, '--format', 'slnx')
    Invoke-DotNet @('new', 'classlib', '-o', $domain)
    Invoke-DotNet @('new', 'classlib', '-o', $application)
    Invoke-DotNet @('new', 'classlib', '-o', $infrastructure)
    Invoke-DotNet @('new', 'webapi', '--use-controllers', '-o', $api)
    Invoke-DotNet @('new', 'xunit3', '-f', 'net10.0', '-o', $tests)

    # Add the projects to the solution
    Invoke-DotNet @('sln', "$Name.slnx", 'add', $domain, $application, $infrastructure, $api, $tests)

    # References point inward: Api/Infrastructure -> Application -> Domain
    Invoke-DotNet @('add', $application, 'reference', $domain)
    Invoke-DotNet @('add', $infrastructure, 'reference', $application)
    # Api references Infrastructure only to register services at startup
    Invoke-DotNet @('add', $api, 'reference', $application, $infrastructure)

    Write-Host "Created $Name in $root" -ForegroundColor Green
}
finally {
    Pop-Location
}
