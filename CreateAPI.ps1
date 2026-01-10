# ===============================================
# Criador de API C# (.NET 8)
# (1) DDD Classico
# (2) Monólito Modular por Feature (1 projeto só)
# EF Core GARANTIDO + RESTORE FORÇADO
# ===============================================

$ErrorActionPreference = "Stop"
Clear-Host

# -----------------------
# Perguntas
# -----------------------
$projectName = Read-Host "Nome do projeto (ex: farmacia)"
$projectType = Read-Host "Tipo de projeto: (1) DDD Classico | (2) Monolito Modular"
$createDocker = Read-Host "Criar Dockerfile e docker-compose? (s/n)"

$root = $PSScriptRoot

# -----------------------
# Solution
# -----------------------
dotnet new sln -n $projectName

# -----------------------
# API
# -----------------------
dotnet new webapi -f net8.0 -n "$projectName.Api"
dotnet sln add "$projectName.Api\$projectName.Api.csproj"

# -----------------------
# Tests
# -----------------------
dotnet new xunit -f net8.0 -n "$projectName.Tests"
dotnet sln add "$projectName.Tests\$projectName.Tests.csproj"

# -----------------------
# EF Core — GARANTIA ABSOLUTA
# -----------------------
$apiCsproj = "$root\$projectName.Api\$projectName.Api.csproj"

Push-Location "$root\$projectName.Api"

dotnet add package Microsoft.EntityFrameworkCore --version 8.0.0
dotnet add package Microsoft.EntityFrameworkCore.Relational --version 8.0.0
dotnet add package Microsoft.EntityFrameworkCore.SqlServer --version 8.0.0
dotnet add package Microsoft.EntityFrameworkCore.Design --version 8.0.0
dotnet add package Microsoft.EntityFrameworkCore.Tools --version 8.0.0

Pop-Location

# ============================================================
# (1) DDD CLÁSSICO
# ============================================================
if ($projectType -eq "1") {

    dotnet new classlib -f net8.0 -n "$projectName.Domain"
    dotnet new classlib -f net8.0 -n "$projectName.Application"
    dotnet new classlib -f net8.0 -n "$projectName.Infrastructure"

    dotnet sln add "$projectName.Domain\$projectName.Domain.csproj"
    dotnet sln add "$projectName.Application\$projectName.Application.csproj"
    dotnet sln add "$projectName.Infrastructure\$projectName.Infrastructure.csproj"

    dotnet add "$projectName.Application\$projectName.Application.csproj" reference "$projectName.Domain\$projectName.Domain.csproj"
    dotnet add "$projectName.Infrastructure\$projectName.Infrastructure.csproj" reference "$projectName.Domain\$projectName.Domain.csproj"
    dotnet add "$projectName.Api\$projectName.Api.csproj" reference "$projectName.Application\$projectName.Application.csproj"

 # =======================
    # Estrutura DDD – PASTAS + PLACEHOLDERS
    # =======================

    # -------- Domain --------
    $domainPath = Join-Path $root "$projectName.Domain"
    $domainFolders = @(
        "Entities",
        "ValueObjects",
        "Aggregates",
        "Interfaces",
        "Events",
        "Specifications"
    )

    foreach ($f in $domainFolders) {
        $fullPath = Join-Path $domainPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

@"
namespace $projectName.Domain.$f;

public class Placeholder { }
"@ | Set-Content "$fullPath\Placeholder.cs"
    }

    # -------- Application --------
    $appPath = Join-Path $root "$projectName.Application"
    $appFolders = @(
        "Services",
        "DTOs",
        "Interfaces",
        "Commands",
        "Queries",
        "Mappers"
    )

    foreach ($f in $appFolders) {
        $fullPath = Join-Path $appPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

@"
namespace $projectName.Application.$f;

public class Placeholder { }
"@ | Set-Content "$fullPath\Placeholder.cs"
    }

    # -------- Infrastructure --------
    $infraPath = Join-Path $root "$projectName.Infrastructure"
    $infraFolders = @(
        "Persistence",
        "Persistence\Mappings",
        "Persistence\Migrations",
        "Repositories",
        "Configurations"
    )

    foreach ($f in $infraFolders) {
        $fullPath = Join-Path $infraPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

@"
namespace $projectName.Infrastructure.$($f -replace '\\','.');

public class Placeholder { }
"@ | Set-Content "$fullPath\Placeholder.cs"
    }

}

# ============================================================
# (2) MONÓLITO MODULAR POR FEATURE
# ============================================================
elseif ($projectType -eq "2") {

    # SharedKernel
    $sharedKernelPath = "$root\$projectName.Api\SharedKernel"
    New-Item $sharedKernelPath -ItemType Directory -Force | Out-Null

@"
namespace $projectName.Api.SharedKernel;

public abstract class Entity
{
    public Guid Id { get; protected set; } = Guid.NewGuid();
}
"@ | Set-Content "$sharedKernelPath\Entity.cs"

    # Modulos
    $modulesRoot = "$root\$projectName.Api\Modulos"
    New-Item $modulesRoot -ItemType Directory -Force | Out-Null

    $modules = @("Login", "Teste")

    foreach ($module in $modules) {

        New-Item "$modulesRoot\$module\Domain\Entities" -ItemType Directory -Force | Out-Null
        New-Item "$modulesRoot\$module\Application\Services" -ItemType Directory -Force | Out-Null
        New-Item "$modulesRoot\$module\Infrastructure\Persistence\Migrations" -ItemType Directory -Force | Out-Null
        New-Item "$modulesRoot\$module\Infrastructure\Repositories" -ItemType Directory -Force | Out-Null
        New-Item "$modulesRoot\$module\Api" -ItemType Directory -Force | Out-Null

@"
using $projectName.Api.SharedKernel;

namespace $projectName.Api.Modulos.$module.Domain.Entities;

public class ${module}Entity : Entity
{
    public string Nome { get; private set; } = string.Empty;
}
"@ | Set-Content "$modulesRoot\$module\Domain\Entities\${module}Entity.cs"

@"
using $projectName.Api.Modulos.$module.Domain.Entities;

namespace $projectName.Api.Modulos.$module.Application.Services;

public class ${module}Service
{
    public ${module}Entity Criar(string nome)
        => new ${module}Entity();
}
"@ | Set-Content "$modulesRoot\$module\Application\Services\${module}Service.cs"

@"
using Microsoft.EntityFrameworkCore;
using $projectName.Api.Modulos.$module.Domain.Entities;

namespace $projectName.Api.Modulos.$module.Infrastructure.Persistence;

public class ${module}DbContext : DbContext
{
    public ${module}DbContext(DbContextOptions<${module}DbContext> options)
        : base(options) { }

    public DbSet<${module}Entity> ${module}s => Set<${module}Entity>();
}
"@ | Set-Content "$modulesRoot\$module\Infrastructure\Persistence\${module}DbContext.cs"

@"
using Microsoft.AspNetCore.Mvc;
using $projectName.Api.Modulos.$module.Application.Services;

namespace $projectName.Api.Modulos.$module.Api;

[ApiController]
[Route("api/$($module.ToLower())")]
public class ${module}Controller : ControllerBase
{
    [HttpGet("ping")]
    public IActionResult Ping()
        => Ok("$module OK");
}
"@ | Set-Content "$modulesRoot\$module\Api\${module}Controller.cs"
    }
}

# -----------------------
# Program.cs
# -----------------------
@"
var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();
app.MapControllers();

app.Run();
"@ | Set-Content "$root\$projectName.Api\Program.cs"

# -----------------------
# RESTORE FINAL (ESSENCIAL)
# -----------------------
dotnet restore

# -----------------------
# Docker
# -----------------------
if ($createDocker -eq "s") {

@"
FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY . .
ENTRYPOINT ["dotnet","$projectName.Api.dll"]
"@ | Set-Content "$root\$projectName.Api\Dockerfile"

@"
version: '3.4'
services:
  api:
    build:
      context: .
      dockerfile: $projectName.Api/Dockerfile
    ports:
      - "8080:80"
"@ | Set-Content "$root\docker-compose.yml"
}

Write-Host "Projeto criado com sucesso."
