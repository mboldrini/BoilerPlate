# ===============================================
# Criador de API C# com DDD + EF Core + Testes (.NET 8)
# ===============================================

$ErrorActionPreference = "Stop"
Clear-Host
Write-Host "=== Criador de API C# com DDD + EF Core + Testes Automatizados (.NET 8) ==="

# Perguntas
$projectName = Read-Host "Nome do projeto (ex: MyApi)"
$useDDD = Read-Host "Deseja criar a estrutura de pastas DDD? (s/n)"
$createExamples = Read-Host "Deseja criar arquivos de exemplo (User, etc)? (s/n)"
$createDocker = Read-Host "Deseja gerar Dockerfile e docker-compose? (s/n)"

# Caminho raiz do script
$root = $PSScriptRoot

# Criação da solution e projetos
dotnet new sln -n $projectName
dotnet new webapi -f net10.0 -n "$projectName.Api"
dotnet new classlib -f net10.0 -n "$projectName.Application"
dotnet new classlib -f net10.0 -n "$projectName.Domain"
dotnet new classlib -f net10.0 -n "$projectName.Infrastructure"

# Adiciona os projetos na solution
dotnet sln add "$projectName.Api/$projectName.Api.csproj"
dotnet sln add "$projectName.Application/$projectName.Application.csproj"
dotnet sln add "$projectName.Domain/$projectName.Domain.csproj"
dotnet sln add "$projectName.Infrastructure/$projectName.Infrastructure.csproj"

# Referências entre projetos
dotnet add "$projectName.Api/$projectName.Api.csproj" reference "$projectName.Application/$projectName.Application.csproj"
dotnet add "$projectName.Application/$projectName.Application.csproj" reference "$projectName.Domain/$projectName.Domain.csproj"
dotnet add "$projectName.Infrastructure/$projectName.Infrastructure.csproj" reference "$projectName.Domain/$projectName.Domain.csproj"
dotnet add "$projectName.Application/$projectName.Application.csproj" reference "$projectName.Infrastructure/$projectName.Infrastructure.csproj"

# Criar projeto de testes
dotnet new xunit -f net10.0 -n "$projectName.Tests"
dotnet sln add "$projectName.Tests/$projectName.Tests.csproj"
dotnet add "$projectName.Tests/$projectName.Tests.csproj" reference "$projectName.Application/$projectName.Application.csproj"
dotnet add "$projectName.Tests/$projectName.Tests.csproj" reference "$projectName.Domain/$projectName.Domain.csproj"

# Instalar pacotes EF Core no Infrastructure
Push-Location "$root\$projectName.Infrastructure"
dotnet add package Microsoft.EntityFrameworkCore
dotnet add package Microsoft.EntityFrameworkCore.Design
dotnet add package Microsoft.EntityFrameworkCore.Tools
Pop-Location

# Instalar pacotes JWT no API
Push-Location "$root\$projectName.Api"
dotnet add package System.IdentityModel.Tokens.Jwt
dotnet add package Microsoft.AspNetCore.Authentication.JwtBearer --version 8.0.0
Pop-Location

# =======================
# Criar pastas DDD
# =======================
if ($useDDD -eq "s") {

    # Domain
    $domainPath = Join-Path $root "$projectName.Domain"
    $domainFolders = @("Entities","ValueObjects","Models","Aggregates","Interfaces","Events","Specifications")
    foreach ($f in $domainFolders) {
        $fullPath = Join-Path $domainPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

        # Criar arquivo placeholder
        $filePath = Join-Path -Path $fullPath -ChildPath "Placeholder.cs"
        if (-Not (Test-Path $filePath)) {
            @"
namespace $projectName.Domain.$f
{
    // Arquivo placeholder para a pasta $f
    public class Placeholder { }
}
"@ | Set-Content -Path $filePath -Encoding UTF8
        }
    }

    # Application
    $applicationPath = Join-Path $root "$projectName.Application"
    $applicationFolders = @("Services","DTOs","Interfaces","Commands","Queries","Mappers")
    foreach ($f in $applicationFolders) {
        $fullPath = Join-Path $applicationPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

        # Criar arquivo placeholder
        $filePath = Join-Path -Path $fullPath -ChildPath "Placeholder.cs"
        if (-Not (Test-Path $filePath)) {
            @"
namespace $projectName.Application.$f
{
    // Arquivo placeholder para a pasta $f
    public class Placeholder { }
}
"@ | Set-Content -Path $filePath -Encoding UTF8
        }
    }

    # Infrastructure
    $infraPath = Join-Path $root "$projectName.Infrastructure"
    $infraFolders = @("Data","Repositories","Services","Configurations")
    foreach ($f in $infraFolders) {
        $fullPath = Join-Path $infraPath $f
        New-Item -Path $fullPath -ItemType Directory -Force | Out-Null

        # Criar arquivo placeholder
        $filePath = Join-Path -Path $fullPath -ChildPath "Placeholder.cs"
        if (-Not (Test-Path $filePath)) {
            @"
namespace $projectName.Infrastructure.$f
{
    // Arquivo placeholder para a pasta $f
    public class Placeholder { }
}
"@ | Set-Content -Path $filePath -Encoding UTF8
        }
    }

    Write-Host "Pastas DDD criadas com placeholders com sucesso!"
}

# =======================
# Criar arquivos de exemplo
# =======================
if ($createExamples -eq "s") {

    # appsettings.json
    $appsettingsPath = Join-Path $root "$projectName.Api\appsettings.json"
    @"
{
  "JwtSettings": {
    "SecretKey": "minha-chave-secreta-muito-segura-1234567890",
    "Issuer": "MeuIssuer",
    "Audience": "MeuAudience",
    "ExpirationMinutes": 60
  }
}
"@ | Set-Content $appsettingsPath -Encoding UTF8

    # Program.cs
    $programPath = Join-Path $root "$projectName.Api\Program.cs"
    @"
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.IdentityModel.Tokens;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

var jwtSettings = builder.Configuration.GetSection("JwtSettings");
var key = Encoding.ASCII.GetBytes(jwtSettings["SecretKey"]);

builder.Services.AddAuthentication(options =>
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.TokenValidationParameters = new TokenValidationParameters
    {
        ValidateIssuerSigningKey = true,
        IssuerSigningKey = new SymmetricSecurityKey(key),
        ValidateIssuer = true,
        ValidIssuer = jwtSettings["Issuer"],
        ValidateAudience = true,
        ValidAudience = jwtSettings["Audience"],
        ValidateLifetime = true,
        ClockSkew = TimeSpan.Zero
    };
});

builder.Services.AddAuthorization();

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

app.Run();
"@ | Set-Content $programPath -Encoding UTF8

    # AuthController.cs
    $controllersPath = Join-Path $root "$projectName.Api\Controllers"
    if (-Not (Test-Path $controllersPath)) { New-Item -Path $controllersPath -ItemType Directory | Out-Null }

    $authControllerContent = @"
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace $projectName.Api.Controllers
{
    [ApiController]
    [Route(""api/[controller]"")]
    public class AuthController : ControllerBase
    {
        private readonly IConfiguration _config;

        public AuthController(IConfiguration config)
        {
            _config = config;
        }

        [HttpPost(""token"")]
        public IActionResult GetToken()
        {
            var jwtSettings = _config.GetSection(""JwtSettings"");
            var key = new SymmetricSecurityKey(Encoding.ASCII.GetBytes(jwtSettings[""SecretKey""]));
            var creds = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

            var claims = new[]
            {
                new Claim(JwtRegisteredClaimNames.Sub, ""usuario_teste""), 
                new Claim(JwtRegisteredClaimNames.Jti, System.Guid.NewGuid().ToString()),
            };

            var token = new JwtSecurityToken(
                issuer: jwtSettings[""Issuer""],
                audience: jwtSettings[""Audience""],
                claims: claims,
                expires: System.DateTime.UtcNow.AddMinutes(int.Parse(jwtSettings[""ExpirationMinutes""])) ,
                signingCredentials: creds
            );

            return Ok(new
            {
                token = new JwtSecurityTokenHandler().WriteToken(token)
            });
        }
    }
}
"@

    Set-Content -Path (Join-Path $controllersPath "AuthController.cs") -Value $authControllerContent -Encoding UTF8
}

# =======================
# Criar Docker
# =======================
if ($createDocker -eq "s") {

    # Dockerfile
    $dockerfilePath = Join-Path $root "$projectName.Api\Dockerfile"
    @"
FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS base
WORKDIR /app
EXPOSE 80

FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY . .
RUN dotnet restore `"$projectName.sln`"
RUN dotnet publish `"$projectName.Api/$projectName.Api.csproj`" -c Release -o /app/publish

FROM base AS final
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "$projectName.Api.dll"]
"@ | Set-Content $dockerfilePath -Encoding UTF8

    # docker-compose.yml
    $dockerComposePath = Join-Path $root "docker-compose.yml"
    @"
version: '3.4'

services:
  api:
    build:
      context: .
      dockerfile: $projectName.Api/Dockerfile
    ports:
      - "8080:80"
"@ | Set-Content $dockerComposePath -Encoding UTF8
}

Write-Host "`nProjeto '$projectName' criado com sucesso com .NET 8!"
