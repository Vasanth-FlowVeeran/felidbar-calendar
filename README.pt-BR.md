![Felidbar — Layouts flexíveis. Cores adaptáveis.](.github/assets/banner.gif)

<p align="center">
  <a href="https://github.com/amnweb/yasb"><img alt="YASB 3.0" src="https://img.shields.io/badge/YASB-3.0-b4befe?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://www.microsoft.com/windows/windows-11"><img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-89b4fa?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://doc.qt.io/qt-6/qtquick-index.html"><img alt="Qt Quick" src="https://img.shields.io/badge/Qt-Quick-a6e3a1?style=for-the-badge&amp;logo=qt&amp;logoColor=a6e3a1&amp;labelColor=313244"></a>
  <a href="https://m3.material.io/styles/color/dynamic-color/overview"><img alt="Material You" src="https://img.shields.io/badge/Material-You-f5c2e7?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="LICENSE"><img alt="Licença MIT" src="https://img.shields.io/badge/Licen%C3%A7a-MIT-f9e2af?style=for-the-badge&amp;labelColor=313244"></a>
</p>

[English](README.md) · **Português brasileiro** · [Instalação](#instalação) · [Galeria](#galeria) · [Versões](changelog.json)

A Felidbar é uma **barra para Windows feita com o [YASB 3](https://github.com/amnweb/yasb)**. Ela começa com 38 px de altura e pode ocupar qualquer borda da tela. Agrupe os controles que usa juntos, escolha entre 24 paletas ou use as cores do Windows ou do papel de parede.

![Detalhes da barra: Clássico com Latte e Pílulas com Tokyo Night](.github/assets/formats.png)

## Instalação

> **A instalação substitui toda a configuração do YASB.** Faça uma cópia da pasta de configuração e das suas alterações locais. A Felidbar usa Qt Quick e exige o YASB 3. Não é compatível com o YASB 2.

Execute o YASB como usuário comum do Windows. Confira se **Segoe UI Variable**, **Material Symbols Rounded** e o Windows PowerShell estão disponíveis. No terminal, execute:

```powershell
yasbc addons install scartoni.felidbar
```

O comando instala a última versão aprovada no catálogo do YASB. Para obter a **v2** com as mudanças no calendário, siga a instalação manual abaixo até a v2 estar disponível no catálogo.

**Atualizações futuras:** faça uma cópia do `config.yaml` ativo, execute `yasbc addons update scartoni.felidbar` e reinicie o YASB. Se personalizou a barra, confira [como recuperar o layout](#recuperar-o-layout-após-uma-atualização).

O gato da Central de controle usa JetBrainsMono NFP quando a fonte está instalada. Caso contrário, a Felidbar desenha um gato vetorial nas cores do tema.

<details>
<summary>Instalação manual e atualizações</summary>

Baixe o [ZIP da versão principal](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip), extraia os arquivos e encerre o YASB. Guarde a configuração antiga em outro local. Copie o **conteúdo** de `felidbar-main` para `%USERPROFILE%\.config\yasb\`, com `config.yaml` na raiz. Inicie o YASB.

Se instalou pelo YASB, procure uma versão mais recente com `yasbc addons update scartoni.felidbar`. Se instalou manualmente, repita os passos acima. Mantenha o backup até conferir a atualização.

</details>

## Personalização

Novos perfis começam em inglês, com Catppuccin Mocha, destaque Lavender e barra no topo em Pílulas. Selecione **Português (Brasil)** no guia inicial. **Pular** mantém as escolhas já feitas. Para reabrir o guia, clique com o botão direito em uma área vazia da barra e escolha **Primeiros passos**. A etapa 3 usa os mesmos controles de **Configurações**. Para ver os destaques de cada versão, escolha **Novidades**.

1. **Aparência** — escolha as cores, ajuste os popups ou adicione pastas à Galeria. A pasta inicial é `~/Pictures`.
2. **Layout da barra** — escolha posição, flutuação e formato. O Clássico reúne cada seção numa superfície. Em Pílulas, você pode unir widgets vizinhos. Nas laterais, o espaçamento diminui quando falta altura e volta ao normal assim que os widgets cabem.
3. **Widgets** — use **Organizar** para mover ou ocultar widgets, **Agrupar** para unir vizinhos em Pílulas e **Texto** para configurar rótulos horizontais e verticais separadamente. As três abas compartilham a prévia até aplicar ou cancelar. **Ajustes** inclui Clima, Calendário e Monitor de hardware.
4. **Atalhos** — personalize as teclas e a tela de abertura do Iniciador rápido e da Galeria.
5. **Geral e sistema** — escolha o idioma, as telas e os avisos de atualização do YASB.

Se você pular o guia sem fazer alterações, o Material You ficará desligado e 18 widgets estarão ativos. Por padrão, o Iniciador rápido só abre com `Alt + Espaço`. Ative o ícone em **Configurações → Widgets → Ajustes → Iniciador rápido**. Ative Atualizações em **Widgets → Organizar**. Você também pode ocultar a Central e o Menu de energia separadamente.

**Novidade da v2:** abra a Central de controle para gerenciar Rede, Bluetooth, Energia e Monitores. Escolha até dez cartões rápidos, além dos controles de áudio e do mini player. Clique na temperatura para abrir a previsão ou na hora e data para ver o calendário, os feriados e os lembretes. Selecione **Ver previsão** no cartão do clima para alternar de tela. Clique com o botão direito no relógio para ver o dia da semana por extenso. O Monitor de hardware exibe CPU, GPU (quando disponível) e RAM. Ative Discos ou Rede em **Widgets → Organizar**.

**Atualizações** verifica Windows Update, Winget e Scoop automaticamente e só aparece quando há atualizações disponíveis. A instalação é manual. Busque **Winget** nas Configurações para ajustar os intervalos de verificação.

![Diagrama das quatro posições da barra](.github/assets/edges.gif)

### Como aplicar mudanças de layout

Alterações de **posição, margens, ordem ou visibilidade de widgets, telas e verificação de atualizações** editam diretamente o `config.yaml` ativo. Com o monitoramento de arquivos ligado, o YASB recarrega as barras automaticamente. Se desativou o monitoramento, recarregue o YASB após salvar. Se editar manualmente, preserve as listas em blocos e a indentação.

### Recuperar o layout após uma atualização

**Widgets unificados:** se editar o YAML à mão, substitua `Notes` e `Todo` por uma entrada `NotesAndTasks`, e `Weather` e `Clock` por uma entrada `Day`. Com o YAML padrão, a migração dos layouts salvos é automática, inclusive nas versões anteriores da v2. Cada widget unificado permanece visível se pelo menos um dos anteriores estava visível.

**Atualização da v1:** Bluetooth e Monitores agora ficam na Central de controle. Se mantém um YAML próprio, remova as entradas avulsas `Bluetooth` e `Displays`. Para discos, use o Monitor de hardware. Aplique eventuais exportações pendentes da v1 antes de atualizar. O guia retoma a etapa anterior e respeita as opções Pular e Concluir.

A Felidbar salva o layout **aplicado** em `layout.json` na pasta de dados. Quando uma versão mais recente inicia com o YAML padrão intacto, ela combina as preferências da barra principal com os novos padrões: posição, margens, telas (todas ou principal), verificação de atualizações, ordem, setores e visibilidade dos widgets. Widgets novos mantêm os padrões da nova versão.

A recuperação é automática sobre a configuração padrão intacta. Mantenha um backup de alterações manuais, como barras extras, IDs de widgets repetidos e listas personalizadas de monitores.

## Assinaturas de calendários (v2)

Clique na hora e selecione o ícone de calendário ao lado do alfinete. Dê um nome ao calendário e cole o **link de assinatura iCal** (HTTPS ou webcal). No Google Agenda, use o endereço secreto no formato iCal. No Outlook, use o link ICS publicado. No iCloud, use um link compartilhado apenas se concordar com as condições de compartilhamento. Links de páginas ou de login não funcionam.

As assinaturas são somente leitura. O calendário apresenta os eventos no horário local e aceita recorrências diárias, semanais, mensais e anuais comuns. Selecione um dia marcado para ver os compromissos. **Entrar** abre links compatíveis do Google Meet, Teams, Zoom ou Webex. A prévia do relógio mostra o próximo evento em até 31 dias. Os lembretes locais permanecem separados.

Ao abrir o calendário ou passar o mouse sobre o relógio, a Felidbar verifica se já passaram 30 minutos desde a última atualização ou 5 minutos após uma falha. Use o botão de atualizar para consultar na hora. Você pode ocultar ou remover cada calendário. A última cópia válida permanece disponível sem conexão. Regras complexas de repetição e mudanças de fuso podem divergir do serviço de origem.

**Privacidade:** trate os links como senhas. Prefira uma variável como `%TRABALHO_ICAL%`, com a URL HTTPS completa no `.env` privado do YASB. Links diretos e conteúdo em cache ficam em texto simples em `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\Clock`. Não publique esses arquivos, links ou dados de eventos. Remover uma assinatura limpa o conteúdo do cache correspondente.

O complemento `amnweb.agenda` é opcional. Se estiver instalado, use esse ID exato no `config.yaml`. Ao reativar o complemento, a prévia do editor respeita as maiúsculas e minúsculas do arquivo QML declarado no `qmldir`.

## Galeria

### Painéis dos widgets

As capturas da v2 usam dados de exemplo. Clique em uma imagem para vê-la em tamanho real.

**Clima e previsão por hora**

![Condições atuais e previsões por hora e para sete dias](.github/assets/forecast.png)

**Notificações e histórico da área de transferência**

![Notificações agrupadas e itens copiados recentemente](.github/assets/inbox.png)

**Monitor de hardware e mixer de volume**

![CPU, GPU, memória, rede e discos ao lado das saídas de áudio e do volume por aplicativo](.github/assets/system.png)

| Calendário | Iniciador rápido |
| --- | --- |
| ![Calendário com feriados e lembretes](.github/assets/calendar.png) | ![Iniciador rápido com resultados de exemplo](.github/assets/launcher.png) |

<details>
<summary>Configurações da barra e dos widgets</summary>

| Cores | Editor de widgets |
| --- | --- |
| ![Paletas e destaques](.github/assets/colors.png) | ![Ordem e grupos](.github/assets/widgets.png) |
| **Layout da barra** | **Texto dos widgets** |
| ![Posição e flutuação](.github/assets/layout.png) | ![Texto horizontal e vertical](.github/assets/labels.png) |
| **Grupos de widgets** | **Clima** |
| ![Agrupamento de widgets vizinhos](.github/assets/groups.png) | ![Localização e unidades](.github/assets/weather.png) |

</details>

**Mídia** — clique no ícone de letra no canto superior direito ou clique com o botão direito na capa. As letras sincronizadas acompanham a música e mantêm o verso atual em foco. Use a seta para voltar. As opções de repetir e embaralhar aparecem quando o player oferece esses recursos.

![Player compacto e letra em modo imersivo com uma faixa de exemplo](.github/assets/media.png)

**Notas e Tarefas** — alterne entre as abas do mesmo painel. Os dados continuam em arquivos separados. Reabra o painel em até dez minutos para continuar uma nota em rascunho. Salve as novas tarefas antes de fechar o painel. Os exemplos usam dados fictícios.

![Notas e Tarefas com exemplos](.github/assets/organizer.png)

**Central de controle** — clique no lápis para abrir Personalizar. Arraste pela alça à esquerda para reordenar os cartões e use as chaves à direita para exibi-los ou ocultá-los. O mini player continua disponível. Encontre o teclado virtual em Acessibilidade e abra o histórico da área de transferência com `Alt + Shift + V`.

![Central de controle e painel de personalização](.github/assets/control-center.png)

<details>
<summary>Acessibilidade, Foco e Menu de energia</summary>

![Controles de acessibilidade e modos de foco](.github/assets/controls.png)

![Menu de energia com uma conta fictícia do Windows](.github/assets/power.png)

</details>

<details>
<summary>As 24 paletas em recortes da barra</summary>

![Felidbar em 24 paletas](.github/assets/palettes.png)

</details>

<details>
<summary>Primeiros passos e atalhos</summary>

![Seleção do idioma](.github/assets/welcome.png)
![Editor de atalhos](.github/assets/shortcuts.png)

</details>

| Atalho padrão | Ação |
| --- | --- |
| `Alt + Espaço` | Iniciador rápido |
| `Ctrl + Alt + W` | Galeria de papéis de parede |
| `Alt + Shift + V` | Histórico da área de transferência |

Resolva conflitos em **Configurações → Atalhos**. A barra também oferece Central de controle, calendário e lembretes, Bluetooth, monitores, mixer de áudio, player com letras sincronizadas, histórico de notificações e bandeja do sistema.

## Integrações opcionais

| Integração | Recurso |
| --- | --- |
| [Matugen](https://github.com/InioX/matugen) | Cores do Material You geradas a partir do papel de parede |
| [Komorebi](https://github.com/LGUG2Z/komorebi) | Layout de janelas e espaços de trabalho |
| [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) | Sensores adicionais pelo servidor HTTP local em `localhost:8085` |

O YASB consulta o Open-Meteo para obter a previsão da localidade escolhida. O calendário consulta os feriados nacionais no [Nager.Date](https://date.nager.at/) usando o código do país do formato regional do Windows e o ano. Cada ano fica salvo em `holidays.json` para uso offline, sem expiração. Você pode desativar os feriados nas opções do Calendário. Ao abrir as letras, o player consulta o LRCLIB com dados da faixa. Alguns controles do Windows e operações de gravação usam PowerShell. O pareamento Bluetooth usa um componente local em C#.

## Ferramenta complementar

Se a Felidbar e a barra de tarefas do Windows ocuparem a borda inferior, o [Taskbar Hide (THide)](https://github.com/amnweb/thide), do amnweb, permite ocultar a barra do Windows e restaurá-la pela bandeja do sistema. O THide funciona de forma independente da Felidbar. [Download opcional](https://github.com/amnweb/thide/releases/latest).

## Solução de problemas

- **Ícones ausentes:** instale Material Symbols Rounded e reinicie o YASB. Se a barra ficar cortada em escala alta, reduza os ícones fixados na bandeja ou os indicadores de hardware.
- **Aplicativo ausente na bandeja:** abra a bandeja ou clique com o botão direito na seta e escolha **Atualizar bandeja**. A Felidbar solicita os ícones cinco segundos após iniciar e ao abrir a bandeja, no máximo uma vez por minuto. A lista rola até o novo ícone sem alterar a ordem salva. Use Ctrl+clique ou Alt+clique para fixar ou desafixar.
- **O layout não mudou:** confira o [monitoramento de arquivos](#como-aplicar-mudanças-de-layout). A barra de tarefas do Windows pode interceptar cliques na mesma borda.
- **Dados e atualizações:** preserve `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` e a pasta `local.clipboardhistory` do widget da área de transferência. Faça backup antes de reparar arquivos ilegíveis.
- **Fechamento ao iniciar:** houve falhas nativas intermitentes nos testes, ainda sem causa confirmada. [Relate](https://github.com/scartoni/felidbar/issues/new/choose) a versão do YASB, os passos e apenas os trechos do log sem dados pessoais. A validação com vários monitores físicos ainda está pendente.

## 💜 Créditos e inspirações

Criada por [scartoni](https://github.com/scartoni), com inspiração em [Catppuccin](https://catppuccin.com/), Material You e [Material 3 Expressive](https://m3.material.io/).

Scartoni mantém a Felidbar, com assistência de IA no desenvolvimento por meio do OpenCode.

Um agradecimento especial aos criadores que inspiraram a Felidbar:

- [MrDLingters](https://github.com/MrDLingters) — [Akira](https://github.com/MrDLingters/Akira_YASB), [Shibumi](https://github.com/MrDLingters/Shibumi_YASB), [Okinami](https://github.com/MrDLingters/Okinami_YASB) e [Kirakira](https://github.com/MrDLingters/Kirakira_YASB)
- [SleepyCatHey](https://github.com/SleepyCatHey) — [Ultimate Win11 Setup](https://github.com/SleepyCatHey/Ultimate-Win11-Setup)
- [AshbornXS](https://github.com/AshbornXS) — [Yasbelestia](https://github.com/AshbornXS/yasbelestia)
- [markox92](https://github.com/markox92) — [Orrery](https://github.com/amnweb/yasb-addons/tree/main/configs/markox92/orrery)

Obrigado aos desenvolvedores do [YASB](https://github.com/amnweb/yasb) e aos [autores de addons](https://github.com/amnweb/yasb-addons) por compartilharem seu trabalho. Consulte os [créditos de terceiros](THIRD_PARTY_NOTICES.md) e a [licença MIT](LICENSE).
