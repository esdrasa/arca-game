# A Arca — Protocolo Reserva #04 (v1.1 — Godot 4.8)

Jogo solo de sobrevivência nuclear, triagem sob pressão e intriga política em etapas, desenvolvido em **Godot 4.8** (`GL Compatibility`) com estética skeuomórfica retrô PS1/PS2 e layout vertical fullscreen mobile (`720×1560`, edge-to-edge).

## Etapas do Jogo
1. **Menu Principal & Intro Narrativa** — Túnel sombrio com sombras caminhando atrás das French Doors, Galeria de Finais desbloqueáveis, estatísticas salvas localmente (`user://arca_save.cfg`) e 4 registros ilustrados pré-apocalípticos.
2. **Fase 1 — O Vagão nos Trilhos (`36 Estações`, `8 Vagas`)** — Triagem inspirada em *Papers, Please* e *Quarantine Zone*: Zoom Facial gratuito para pistas visuais de contaminação/espionagem, Geiger (6 cargas) e Dossiê (7 acessos) limitados, aparição única do Pai & Criança doente e invasões letais rápidas (Cachorro Radioativo, Rato Radioativo e Maníaco Armado).
3. **Fase 2 — O Confinamento (`12 Ciclos`, `6 Salas`, `6 Mini-Games`)** — Corte lateral interativo com câmera zoom, pool dinâmico de 17 eventos com diálogos em múltiplas falas estrelados pelos moradores embarcados, 6 mini-games táteis (*Fios*, *Osciloscópios*, *Teclado 3×3*, *Válvulas*, *Bio-Scanner de Descontaminação* e *Sintonizador de Rádio*) cuja dificuldade reage aos especialistas vivos, e aparição surpresa da Assombração após o 10º ciclo.
4. **Fase 3 — A Abertura da Arca (`4 Atos Cinemáticos`, `6 Finais`)** — Rampa hidráulica, 4 atos ilustrados e relatório final completo: *O Milagre da Arca #04 (Secreto)*, *Novo Amanhecer — Paz Até Quando?*, *A Pax Tecnocrática*, *Sobreviventes das Cinzas*, *Os Últimos Náufragos* e *Futuro Radioativo Condenado*.

## Recursos Mobile & Acessibilidade
* **Pausa segura e botão Voltar do Android:** o gesto/botão Voltar e mudanças de foco pausam o jogo com menu próprio sem encerrar o app.
* **Persistência (`SaveManager`):** salva automaticamente volume, mudo, vibração tátil, redução de tremores/flashes, finais desbloqueados e estatísticas.
* **Seeds reproduzíveis:** cada partida gera uma `SEED #XXXXXX` que determina fila, ameaças e eventos da Fase 2.

## Como rodar e testar
* **Jogar no editor:** abra `project.godot` no **Godot 4.8** e pressione **F5**.
* **Rodar testes automatizados + simulação de 500 partidas (CLI):**
  ```bash
  godot --headless --path . res://tests/test_runner.tscn
  ```
* **Exportar APK (`arm64-v8a`, direto para testes):** preset `"Android"` em `export_presets.cfg`.
* **Exportar AAB (Play Store, `target_sdk=35`):** instale o Template de Build Android no Godot e use o preset `"Android Play Store (AAB)"`.

## Estrutura do Projeto
* `autoload/` — `SaveManager`, `EventBus`, `GameState`, `AudioManager` (SFX + haptics) e `PauseManager`.
* `scripts/data/` — `Tags`, `ResidentData` e `ArkEvent`.
* `data/` — `CandidatesFactory` (36 estações reproduzíveis por seed) e `EventsFactory` (17 eventos em faixas dinâmicas).
* `scenes/menu/`, `scenes/intro/`, `scenes/phase1_gate/`, `scenes/phase2_ark/`, `scenes/phase3_ending/` — Cenas completas do jogo.
* `tests/` — Suite automatizada (`test_runner.tscn` + `run_tests.gd`).
* `docs/` — [PROPOSTAS_MELHORIAS.md](docs/PROPOSTAS_MELHORIAS.md).
