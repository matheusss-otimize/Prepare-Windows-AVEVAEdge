# Setup do Windows para AVEVA Edge

Este repositório contém um script PowerShell criado para preparar o Windows para a instalação do **AVEVA Edge**, habilitando recursos e dependências normalmente exigidos em ambientes com IIS, componentes web e suporte a tecnologias utilizadas por aplicações SCADA/HMI.

## Objetivo

O script tem como objetivo automatizar a preparação inicial do Windows, reduzindo o trabalho manual de ativar recursos opcionais do sistema operacional antes da instalação do AVEVA Edge.

Entre os recursos tratados pelo script estão:

- IIS - Internet Information Services
- ASP / ASP.NET
- ISAPI Extensions
- ISAPI Filters
- CGI
- .NET Framework 3.5
- .NET Framework 4.x
- IIS Management Console
- Regras opcionais de firewall para HTTP/HTTPS
- Instalação opcional dos Visual C++ Redistributables via `winget`

## Nome sugerido do script

```powershell
Prepare-Windows-AVEVAEdge.ps1
