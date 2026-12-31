# A Arca — Análise do Projeto e Propostas de Melhoria

> Análise feita em 31/12/2026 sobre a branch `android-vertical` (commit `7143c3b`).
> Base: ~10.400 linhas de GDScript em 26 scripts, 92 texturas (17,2 MB), APK de depuração com 71,5 MB.

## Resumo executivo

O jogo já tem um loop completo (Menu → Intro → Fase 1 → Fase 2 → Fase 3/Derrota), identidade visual forte e conteúdo narrativo rico. Os maiores riscos para uma **v1 publicável** hoje não são de conteúdo, e sim de **robustez mobile** (botão voltar, pausa, persistência), **rejogabilidade da Fase 2** (eventos fixos por ciclo) e **preparação para a loja** (AAB, tamanho do APK, versionamento).

| Prioridade | Tema | Impacto | Esforço |
|---|---|---|---|
| 🔴 P0 | Botão voltar do Android + menu de pausa | Evita perder a partida sem querer | Baixo |
| 🔴 P0 | Salvar configurações e progresso (finais desbloqueados) | Retenção | Baixo/Médio |
| 🔴 P0 | Build AAB para a Play Store + `target_sdk` | Requisito de publicação | Médio |
| 🟠 P1 | Pool de eventos por ciclo na Fase 2 | Rejogabilidade | Médio |
| 🟠 P1 | Remover assets mortos + compressão de texturas | APK ~40% menor | Baixo |
| 🟠 P1 | Corrigir inconsistências de números (8/12 vagas, 30/36 estações) | Coerência | Baixo |
| 🟡 P2 | Mover dados narrativos para Resources/JSON | Velocidade de criação de conteúdo | Médio |
| 🟡 P2 | Testes automatizados + CI de build | Evita regressões | Médio |
| 🟡 P2 | Unificar `main` (desktop) e `android-vertical` | Fim de manutenção dupla | Alto |
| 🟢 P3 | Galeria de finais, haptics, desafio diário, localização EN | Polimento e alcance | Variado |

---

## 1. Robustez mobile (P0)

### 1.1 Botão "voltar" fecha o jogo sem aviso
Nenhum script trata `NOTIFICATION_WM_GO_BACK_REQUEST`. No Android, o padrão do Godot (`quit_on_go_back = true`) **encerra o app** — um toque acidental no gesto de voltar do S24+ destrói a partida.

**Proposta**
- Em `project.godot`: `application/config/quit_on_go_back=false`.
- Criar um autoload `PauseManager` que trate `NOTIFICATION_WM_GO_BACK_REQUEST` e `NOTIFICATION_APPLICATION_FOCUS_OUT` abrindo um **menu de pausa** (Continuar / Opções / Voltar ao menu), com `get_tree().paused = true`.
- Marcar o menu de pausa e o `AudioManager` com `process_mode = PROCESS_MODE_ALWAYS`.

### 1.2 Ausência de pausa durante a Fase 1
O cronômetro de 210 s de [gate_scene.gd](file:///C:/Users/Esdras/Documents/GitHub/arca-game/scenes/phase1_gate/gate_scene.gd) não pode ser pausado. Uma notificação ou ligação no meio da triagem é punitiva. O menu de pausa acima resolve.

### 1.3 `await` sobre nós que podem ter sido liberados
Há 24 `await get_tree().create_timer(...)` (ex.: `_schedule_rush_threat`, `_on_block_rush`, susto da Roxy). Se a cena mudar durante a espera (derrota, volta ao menu), o código retoma num objeto liberado.

**Proposta:** após cada `await`, checar `if not is_inside_tree(): return`, ou usar `Tween`/`Timer` filhos do nó (são liberados junto com ele).

### 1.4 Área segura (câmera punch-hole / barra de gestos)
O layout `720×1560` é fixo. Em aparelhos com outras proporções ou notch maior, o HUD do topo pode ficar sob a câmera.

**Proposta:** ler `DisplayServer.get_display_safe_area()` no início e aplicar uma margem superior/inferior a um `MarginContainer` raiz.

### 1.5 Haptics
Zero chamadas a `Input.vibrate_handheld()`. Vibrações curtas aumentam muito a tensão no mobile:
- porta batida a tempo (30 ms), invasão letal (400 ms), susto da Roxy (250 ms), clique do Geiger em níveis perigosos.
- Adicionar opção "Vibração" no menu de opções.

---

## 2. Persistência e meta-progressão (P0/P3)

Hoje não há `ConfigFile`, `FileAccess` nem `user://` no projeto — **nada é salvo**.

**Proposta — `autoload/save_manager.gd`**
```gdscript
const PATH := "user://arca_save.cfg"
func save_settings(volume: float, muted: bool, vibration: bool) -> void
func unlock_ending(id: String) -> void        # miracle_cure, fragile_peace...
func register_run(result: Dictionary) -> void # estatísticas
```
- **Configurações:** volume/mudo do [main_menu.gd](file:///C:/Users/Esdras/Documents/GitHub/arca-game/scenes/menu/main_menu.gd) persistidos entre sessões.
- **Galeria de finais (6 + derrotas):** silhuetas bloqueadas no menu, incentivando novas partidas — especialmente o final secreto da cura.
- **Estatísticas:** partidas, espiões barrados, mortes por cachorro/rato/maníaco, vezes que a família foi salva.
- **Pular intro** automaticamente após a primeira vez.

---

## 3. Rejogabilidade e design (P1)

### 3.1 Fase 2 é determinística por ciclo
[events_factory.gd](file:///C:/Users/Esdras/Documents/GitHub/arca-game/data/events_factory.gd) usa `match cycle` com **um evento fixo por ciclo** (só os ciclos 6 e 9 têm variação condicional). Na segunda partida o jogador já sabe o que vem.

**Proposta**
- Agrupar eventos em **faixas** (início 1–4, meio 5–8, fim 9–12) com 3–4 eventos por faixa, sorteados sem repetição.
- Manter âncoras narrativas fixas: Ciclo 1 (reator), Ciclo 11 (Assembleia do Novo Mundo), Ciclo 12 (checagem final).
- Pesar o sorteio pelos moradores embarcados (ex.: com espião não exposto, aumenta a chance de sabotagem).

### 3.2 Pouca variedade de mini-games
Só há 4 tipos e o uso é desigual: `valves` ×4, `wires` ×2, `reactor_seq` ×1, `distributor` ×1. Quatro dos 12 ciclos não têm mini-game.

**Ideias novas (no espírito de *Among Us* / *Keep Talking*):**
| Mini-game | Mecânica | Especialista |
|---|---|---|
| Descontaminação | Arrastar o scanner sobre o corpo e achar focos | Médico |
| Decifrar transmissão | Sintonizar frequência + código Morse | Cientista da computação |
| Triagem de rações | Separar latas boas/estragadas por data/estado | Biólogo |
| Mediação | Escolher frases sob pressão de tempo (barra de tensão) | Religioso/Psicólogo |
| Vedar duto | Sequência rítmica de soldagem | Engenheiro |

### 3.3 Fase 1: contaminação e espionagem pouco punitivas a curto prazo
Embarcar um contaminado custa `+20` de contaminação, mas o efeito só aparece na Fase 2. Sugestões:
- Feedback imediato discreto no vagão (tosse, Geiger do vagão subindo no HUD).
- Um "relatório de embarque" ao final da Fase 1 revelando **parcialmente** o que entrou ("2 leituras anômalas a bordo").

### 3.4 Prioridade dos finais
Em `GameState.evaluate_ending()`, `internal_contamination >= 42` vence qualquer outro final (exceto a cura). Um jogador com excelente política e 42% de radiação recebe o pior final. Considerar um **sistema de pontuação por final** (o maior escore vence) em vez de uma cadeia rígida de `if`, ou elevar o limiar para ~55.

### 3.5 Tutorial
Não há onboarding interativo. Propor que a **primeira estação** seja guiada (setas apontando para Zoom, Geiger, Dossiê) e sem invasão possível — e que a primeira invasão seja telegrafada.

### 3.6 Semente de partida / desafio diário
Todos os `RandomNumberGenerator` usam `randomize()`. Centralizar numa seed da partida permitiria:
- **Desafio diário** (mesma fila para todos).
- Reproduzir bugs relatados ("seed 48213").

---

## 4. Coerência de conteúdo (P1)

Comentários e textos divergem dos valores reais do jogo:

| Local | Diz | Real |
|---|---|---|
| Cabeçalho de [candidates_factory.gd](file:///C:/Users/Esdras/Documents/GitHub/arca-game/data/candidates_factory.gd) | "30 estações (12 vagas)" | `RUN_QUEUE_SIZE = 36`, `MAX_ARK_SLOTS = 8` |
| `_inject_random_threats` | "Para 30 estações…" | 36 |
| `create_station_stops` | "cada estação pode ter 1 ou 2 pessoas" | sempre 1 |
| [README.md](file:///C:/Users/Esdras/Documents/GitHub/arca-game/README.md) | "480×270 pixel-art", "10 candidatos", `PortraitView` | 720×1560, 64 na fila, `WagonDoorView` |
| Seu lore original | 12 vagas / 30 estações | 8 / 36 |

**Proposta:** decidir os números canônicos e centralizá-los em `GameState` (`MAX_ARK_SLOTS`, `TOTAL_STATIONS` — esta última constante existe mas não é usada pela factory). Textos da intro e do HUD devem interpolar as constantes em vez de valores fixos.

---

## 5. Tamanho do APK e performance (P1)

### 5.1 Assets e código mortos (~6,5 MB)
Sem nenhuma referência no código:
- `assets/textures/portraits/` — 10 JPGs, **6,1 MB**
- `assets/textures/chars/char_raider_invader.png`
- `scenes/phase1_gate/portrait_view.gd` (246 linhas)
- `shaders/character_cutout.gdshader`

### 5.2 Compressão de texturas
90 de 92 texturas estão em `compress/mode=0` (lossless). Os fundos fotográficos (`station_*.jpg`, `ark_world_opening.jpg`, `tex_hazard_grunge.png`, ~700 KB cada) não precisam disso.
- Fundos e texturas grandes: **VRAM Compressed (ETC2/ASTC)** ou Lossy 0.8.
- Sprites de personagem: manter lossless (preserva o recorte limpo que acabamos de fazer).

### 5.3 Arquiteturas
`armeabi-v7a` + `arm64-v8a` duplicam as bibliotecas nativas. Para a Play Store via AAB isso é dividido automaticamente; para APK direto, exportar só `arm64-v8a` corta ~20 MB.

### 5.4 Desenho por frame
21 controles chamam `queue_redraw()` em `_process`, incluindo fundos estáticos. Em mobile isso custa bateria.
- Separar camadas estáticas (fundo, moldura metálica) em `TextureRect`/nós que só redesenham quando necessário.
- Opção "Economia de bateria" limitando `Engine.max_fps = 30` fora das invasões.

**Estimativa combinada:** APK de 71 MB → ~35–40 MB.

---

## 6. Arquitetura e manutenção (P2)

### 6.1 Dados narrativos dentro do código
Os 6 finais (≈350 linhas de dicionários em [game_state.gd](file:///C:/Users/Esdras/Documents/GitHub/arca-game/autoload/game_state.gd)), os 12 eventos e os ~30 candidatos escritos à mão estão em GDScript.

**Proposta:** migrar para `Resource` customizados (`EndingData.tres`, `ArkEventData.tres`, `CandidateData.tres`) ou JSON em `data/content/`. Benefícios: editar texto no Inspector, permitir localização, `GameState` volta a ter só estado (~200 linhas).

### 6.2 EventBus subutilizado
Dos 6 sinais declarados em `event_bus.gd`, só `resources_changed` é usado (4 emits, 1 connect). `room_selected`, `crisis_started`, `crisis_resolved`, `resident_status_changed` estão mortos. Ou remover, ou usá-los para desacoplar HUD/atores do `ark_scene.gd` (671 linhas).

### 6.3 Layout por coordenadas absolutas
Mais de 270 literais `Vector2(...)` posicionam UI (`minigame_panel.gd` 53, `ending_scene.gd` 50, `main_menu.gd` 49). Isso amarra cada tela a 720×1560 e é a causa raiz de precisar de duas branches.

**Proposta gradual:** novas telas com `VBoxContainer`/`MarginContainer`/anchors; refatorar as antigas aos poucos, começando pelos modais (opções, manual, pausa).

### 6.4 Duas branches divergentes
`main` (desktop 1280×720) está 2 commits à frente e `android-vertical` 7. Cada correção (ex.: rato letal) precisa ser portada à mão.

**Proposta:** com 6.3 resolvido, uma única base com layout responsivo (retrato no mobile, paisagem no desktop via `DisplayServer.screen_get_orientation` / proporção da janela). Até lá, extrair a **lógica** (`GameState`, factories, regras de invasão) para arquivos idênticos nas duas branches e fazer cherry-pick apenas deles.

### 6.5 Strings mágicas
Traits e tags (`"terminal_illness"`, `"rad_dog"`, `"nuclear_scientist"`) são strings repetidas em vários arquivos — um erro de digitação passa em silêncio. Centralizar em `const` ou `enum` num `scripts/data/tags.gd`.

---

## 7. Qualidade, testes e CI (P2)

Não existem testes. Sugestões com **GUT** ou **gdUnit4**:
- `CandidatesFactory.create_station_stops()` sempre gera 36 estações, exatamente **1** família, pelo menos 1 maníaco/cachorro/rato nas 12 primeiras.
- `evaluate_ending()` retorna o final esperado para estados conhecidos (tabela de casos).
- `is_ark_collapsed()` em cada recurso zerado.
- **Simulação de balanceamento:** rodar 1.000 partidas com decisões aleatórias e registrar a distribuição de finais/derrotas — mostra rapidamente se algum final é inalcançável ou dominante.

**CI (GitHub Actions):** usar a imagem `barichello/godot-ci` para rodar os testes e exportar o APK a cada push, anexando-o como artefato.

---

## 8. Publicação (P0 para loja)

- **AAB:** a Play Store exige Android App Bundle → `gradle_build/use_gradle_build=true`, `export_format=1` (instalar o template Android build via *Projeto → Instalar Template de Build Android*).
- **`target_sdk`:** definir 35 (exigência atual da Play); hoje está vazio.
- **Keystore de release** separada da de debug, fora do repositório.
- **`version/code`** está fixo em `1` — automatizar incremento por build.
- **Ícone adaptativo** (foreground/background) e **splash** temático (porta de aço + LED verde).
- **Página da loja:** 6–8 screenshots verticais (família na porta, invasão do cachorro, corte da Arca, final do amanhecer) e um trailer curto de 20–30 s.
- **Classificação indicativa:** temas de violência e morte infantil implícita → preparar o questionário IARC.

---

## 9. Acessibilidade e alcance (P3)

- **Localização EN/ES:** nenhuma string usa `tr()`. Inglês amplia muito o público em Steam/Play. Fazer junto com 6.1.
- **Velocidade do texto** e opção de **reduzir tremores/flashes** (explosões, susto da Roxy) — importante para fotossensibilidade.
- **Daltonismo:** pistas de contaminação dependem de vermelho/verde; adicionar ícone ou forma além da cor.
- **Tamanho de fonte** ajustável (pequeno/médio/grande) no menu de opções.

---

## Roteiro sugerido

```mermaid
flowchart LR
    A["Sprint 1 (P0)<br/>Pausa + voltar<br/>SaveManager<br/>Limpeza de assets"] --> B["Sprint 2 (P1)<br/>Pool de eventos<br/>2 mini-games novos<br/>Números canônicos"]
    B --> C["Sprint 3 (P2)<br/>Dados em Resources<br/>Testes + simulação<br/>CI de APK"]
    C --> D["Sprint 4 (Loja)<br/>AAB + target SDK 35<br/>Galeria de finais<br/>Haptics + EN"]
```

**Sugestão de próximo passo:** começar pelo Sprint 1 — são mudanças pequenas, de baixo risco, e eliminam os problemas que um jogador perceberia já nos primeiros minutos no celular.
