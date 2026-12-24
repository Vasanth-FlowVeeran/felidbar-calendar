# Felidbar

![Felidbar • Material 3 Expressive para Windows](.github/assets/GitHub-Banner.png)

<p align="center">
  <a href="https://github.com/amnweb/yasb"><img alt="YASB 3.0" src="https://img.shields.io/badge/YASB-3.0-b4befe?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://www.microsoft.com/windows/windows-11"><img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-89b4fa?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://doc.qt.io/qt-6/qtquick-index.html"><img alt="Qt Quick" src="https://img.shields.io/badge/Qt-Quick-a6e3a1?style=for-the-badge&amp;logo=qt&amp;logoColor=a6e3a1&amp;labelColor=313244"></a>
  <a href="https://m3.material.io/styles/color/dynamic-color/overview"><img alt="Material You" src="https://img.shields.io/badge/Material-You-f5c2e7?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge&amp;labelColor=313244"></a>
</p>

[English](README.md) · **Português brasileiro** · [Instalação](#instalação) · [Galeria](#galeria) · [Histórico de mudanças](changelog.json)

A Felidbar leva o Material 3 Expressive ao [YASB 3](https://github.com/amnweb/yasb). Uma barra superior compacta de 38 px, com cores adaptáveis, grupos configuráveis e controles para o dia a dia.

## Recursos

- Escolha **Clássico ou Pílulas**, barra de largura completa ou flutuante e cores de uma paleta, do Windows ou do papel de parede.
- **Central de Controle:** rede, Bluetooth, energia, monitores, acessibilidade, áudio e mini player. Reordene até dez atalhos rápidos; periféricos Logitech compatíveis aparecem quando detectados.
- **Calendário e clima:** previsão, feriados, lembretes locais, alarmes, temporizadores e assinaturas iCal somente leitura.
- **Produtividade:** Iniciador rápido, notas e tarefas, área de transferência, galeria de wallpapers e controles de mídia.
- **Sistema:** CPU, GPU, RAM, discos, histórico de rede, notificações, bandeja, Windows Update e Winget/Scoop. A instalação das atualizações continua sendo uma ação do usuário.
- **Komorebi:** indicadores de espaços de trabalho, layouts ativos e atalhos WHKD quando configurados.

## Instalação

> **A Felidbar substitui sua configuração do YASB.** Faça backup da configuração e dos dados pessoais primeiro. Execute o YASB como usuário normal.

Requisitos: YASB 3 (não YASB 2), Windows 11, Segoe UI Variable, Material Symbols Rounded e Windows PowerShell. O ícone de gato usa JetBrainsMono NFP quando disponível, com alternativa vetorial.

### Catálogo oficial

```powershell
yasbc addons install scartoni.felidbar
```

O catálogo oficial oferece a v1. Este repositório e o ZIP da `main` contêm a revisão mais recente da v2, disponível para instalação manual e testes. A atualização do catálogo ainda não foi publicada.

<details>
<summary>Instalar pelo GitHub ou atualizar uma instalação manual</summary>

Baixe o [ZIP da branch main](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip), extraia, encerre o YASB e mova a configuração anterior para um local seguro. Copie o conteúdo da pasta extraída para `%USERPROFILE%\.config\yasb\`, com o `config.yaml` na raiz. Inicie o YASB novamente. Guarde o backup até conferir a nova configuração.

</details>

Para uma instalação gerenciada pelo catálogo, faça backup do YAML ativo e execute:

```powershell
yasbc addons update scartoni.felidbar
```

Reinicie o YASB e confira as [opções de recuperação do layout](#recuperar-o-layout-após-uma-atualização). Para uma instalação manual, repita os passos anteriores.

## Galeria

As prévias ilustrativas usam dados, cores e leituras de hardware de exemplo. O conteúdo real depende da sua configuração.

![Central de Controle, personalização e mixer de áudio](.github/assets/03-Control-Center.png)
![Notas, tarefas expansíveis, calendário e previsão](.github/assets/04-Everyday-essentials.png)
![Notificações, atualizações, bandeja e Komorebi](.github/assets/07-Quick-Tools.png)
![Monitor de hardware: visão geral, CPU, GPU, memória e rede](.github/assets/05-Hardware-Monitor.png)

<details>
<summary>Aparência, formatos e cores adaptáveis</summary>

![Clássico e Pílulas — barra de largura completa e flutuante](.github/assets/01-Make-it-yours.png)
![Cores adaptáveis e configurações de aparência](.github/assets/02-Adaptive-colors.png)

</details>

<details>
<summary>Organização dos widgets e atalhos</summary>

![Configurações, organização dos widgets e atalhos](.github/assets/06-Settings-Customization.png)

</details>

<details>
<summary>Arte de capa</summary>

![Capa da Felidbar](.github/assets/00-Cover.png)

</details>

## Personalização

Novos perfis começam em inglês com Catppuccin Mocha, destaque Lavender e barra superior no modo Pílulas. Use **Primeiros passos** para configurar a barra. Clique com o botão direito em uma área vazia para acessar o guia novamente ou abrir as Configurações.

| Configurações | O que personalizar |
| --- | --- |
| Aparência | Cores, estilo dos popups e pastas de wallpapers (inicialmente `~/Pictures`) |
| Layout da barra | Clássico ou Pílulas, margens flutuantes e superfície da barra |
| Widgets | Organizar ou ocultar widgets, unir vizinhos, escolher rótulos e opções |
| Atalhos | Atalhos globais e tela em que os lançadores são abertos |
| Geral e sistema | Idioma, telas e notificações de atualização |

Abra **Personalizar** na Central de Controle para organizar ou ocultar os atalhos e painéis de áudio e mídia. Logitech só aparece quando o monitor nativo detecta periféricos compatíveis. A bandeja tem os modos Lista e Compacto, com cinco ícones por linha no Compacto.

Em **Configurações → Widgets**, use **Ajustes → Iniciador rápido** para mostrar o ícone e **Organizar** para escolher os indicadores de hardware. Clique na temperatura para ver a previsão ou no relógio para abrir o calendário. Selecione **Ver previsão** para trocar de tela. O player oferece letras sincronizadas quando disponíveis, além de repetição e reprodução aleatória quando o aplicativo permite.

**Notas e Tarefas** compartilham o painel, mas salvam os registros em arquivos separados. As notas são salvas enquanto você digita. Voltar ou fechar o painel encerra a edição e remove a nota se ela ficou em branco.

Expanda tarefas com texto cortado para ler o conteúdo completo. Ao editar uma tarefa, pressione Enter, clique fora do editor ou feche o painel para confirmar. Esc cancela. Uma edição em branco mantém o texto original. Uma **nova tarefa** mantém texto, prazo e prioridade na memória ao fechar o painel, sem limite de tempo. Adicione a tarefa antes de recarregar ou encerrar o YASB.

| Atalho padrão | Ação |
| --- | --- |
| Alt + Espaço | Iniciador rápido |
| Ctrl + Alt + W | Galeria de papéis de parede |
| Alt + Shift + V | Histórico da área de transferência |

Resolva conflitos de teclas em **Configurações → Atalhos**.

### Como aplicar mudanças de layout

Ao aplicar margens, ordem ou visibilidade dos widgets, telas ou opções de atualização, a Felidbar grava o `config.yaml` ativo. Com monitoramento de arquivos habilitado, o YASB recarrega as barras. Caso contrário, recarregue o YASB depois de salvar. A barra fica apenas no topo. Escolha Clássico ou Pílulas, com a barra reta ou flutuante.

### Recuperar o layout após uma atualização

- Faça backup do YAML ativo e da pasta de dados correspondente antes de atualizar, sobretudo se usar uma configuração personalizada ou várias barras.
- A inicialização não regrava o `config.yaml`. Abra **Configurações** para decidir sobre uma recuperação pendente. **Restaurar** grava a proposta no arquivo ativo. **Manter atual** não altera o YAML e, na recuperação de um perfil salvo, substitui esse perfil pelo layout atual. Fechar a janela adia a decisão. Resolva a pendência antes de aplicar outras mudanças no YAML.
- A Felidbar só combina `layout.json` com o YAML de fábrica intacto. Também pode propor a conversão de um bloco `primary-bar` antigo reconhecido para o topo, adaptando margens e preservando ordem e visibilidade. Se os arquivos mudarem antes da confirmação, revise-os e recarregue o YASB. Confira manualmente barras extras, IDs repetidos e listas de telas personalizadas. Preferências e registros permanecem no DataFolder.
- `Notes` e `Todo` passam a ser `NotesAndTasks`; `Weather` e `Clock` passam a ser `Day`. Cada par permanece visível se pelo menos um dos widgets estava ativo. Remova do YAML personalizado as entradas independentes de Bluetooth e Monitores, agora na Central. Os indicadores de disco e rede ficam no Monitor de hardware.
- Um ID físico de disco salvo não é reatribuído automaticamente. Escolha uma letra em **Widgets → Ajustes → Monitor de hardware**.

## Assinaturas de calendários

Abra o relógio e selecione **Agendas**. Adicione um nome e um link de assinatura iCal (HTTPS/webcal). No Google Agenda, use o endereço privado iCal; no Outlook, o link ICS publicado; no iCloud, um link compartilhado com as permissões adequadas. Links de páginas e de login não são links iCal.

As assinaturas são somente leitura. Selecione dias marcados para ver os eventos no horário local, incluindo recorrências comuns. **Entrar** abre links compatíveis do Google Meet, Teams, Zoom ou Webex. Os lembretes locais são separados. Ao abrir o calendário ou passar o cursor no relógio, a barra verifica se já passaram 30 minutos desde a última atualização ou 5 após uma falha. Use Atualizar para verificar na hora. Os eventos em cache permanecem disponíveis se uma atualização falhar. Recorrências e fusos horários complexos podem divergir do provedor.

**Privacidade:** trate links de assinatura como senhas. Prefira uma variável privada no `.env` do YASB, como `%WORK_ICAL%`. URLs diretas e eventos em cache são armazenados localmente em texto simples na pasta de dados da Felidbar; nunca os inclua em imagens ou relatórios públicos.

O addon independente `amnweb.agenda` é opcional. Se estiver instalado, use seu ID exato no `config.yaml`.

## Integrações e dados

| Integração opcional | O que adiciona |
| --- | --- |
| [Matugen](https://github.com/InioX/matugen) | Cores Material You a partir do papel de parede |
| [Komorebi](https://github.com/LGUG2Z/komorebi) | Layouts e espaços de trabalho |
| [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) | Temperatura da CPU via `http://localhost:8085/data.json`. GPU e unidades usam monitores nativos do YASB. |

O clima usa Open-Meteo para a localidade escolhida; feriados nacionais usam [Nager.Date](https://date.nager.at/) conforme país e ano do formato regional do Windows. Os feriados em cache funcionam offline. Ao abrir letras, o LRCLIB é consultado com o título e o artista. As assinaturas de calendário consultam o provedor configurado. Alguns controles do Windows e operações protegidas de gravação usam PowerShell; o pareamento Bluetooth usa um componente local em C#.

O [Taskbar Hide (THide)](https://github.com/amnweb/thide), do amnweb, permite ocultar a barra do Windows e restaurá-la pela bandeja do sistema. O THide funciona de forma independente da Felidbar. [Download opcional](https://github.com/amnweb/thide/releases/latest).

## Solução de problemas

- **Ícones ausentes:** instale Material Symbols Rounded e reinicie o YASB. Se a barra ficar cortada em escala alta, reduza os widgets visíveis ou ícones fixados.
- **Aplicativos ausentes na bandeja:** execute o YASB como usuário normal, abra a bandeja ou clique com o botão direito na seta e escolha Atualizar bandeja. Por padrão, Alt + clique esquerdo fixa ou desafixa o ícone.
- **O layout não mudou:** confira o monitoramento de arquivos e [como aplicar mudanças de layout](#como-aplicar-mudanças-de-layout).
- **Dados:** faça backup de `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` e da pasta `local.clipboardhistory` antes de reparar ou atualizar.
- **Fechamento inesperado:** [abra uma issue](https://github.com/scartoni/felidbar/issues/new/choose) com a versão do YASB, passos para reproduzir e trechos de log revisados. Não inclua caminhos privados, tokens, URLs iCal, notificações pessoais ou eventos.

A validação prolongada e com vários monitores físicos continua em andamento.

## 💜 Créditos e inspirações

Criada por [scartoni](https://github.com/scartoni), com inspiração em [Catppuccin](https://catppuccin.com/), Material You e [Material 3 Expressive](https://m3.material.io/).

Scartoni mantém a Felidbar, com assistência de IA no desenvolvimento por meio do OpenCode.

Um agradecimento especial aos criadores que inspiraram a Felidbar:

- [MrDLingters](https://github.com/MrDLingters) — [Akira](https://github.com/MrDLingters/Akira_YASB), [Shibumi](https://github.com/MrDLingters/Shibumi_YASB), [Okinami](https://github.com/MrDLingters/Okinami_YASB) e [Kirakira](https://github.com/MrDLingters/Kirakira_YASB)
- [SleepyCatHey](https://github.com/SleepyCatHey) — [Ultimate Win11 Setup](https://github.com/SleepyCatHey/Ultimate-Win11-Setup)
- [AshbornXS](https://github.com/AshbornXS) — [Yasbelestia](https://github.com/AshbornXS/yasbelestia)
- [markox92](https://github.com/markox92) — [Orrery](https://github.com/amnweb/yasb-addons/tree/main/configs/markox92/orrery)

Obrigado aos desenvolvedores do [YASB](https://github.com/amnweb/yasb) e aos [autores de addons](https://github.com/amnweb/yasb-addons) por compartilharem seu trabalho. Consulte os [créditos de terceiros](THIRD_PARTY_NOTICES.md) e a [licença MIT](LICENSE).
