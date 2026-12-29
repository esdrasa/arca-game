# A Arca (MVP — Godot 4.8)

Esqueleto jogável de sobrevivência nuclear e intriga política em etapas, feito em **Godot 4.8** (resolução base pixel-art `480×270`, renderer `GL Compatibility`).

## Como abrir e rodar
1. Abra o **Godot Engine 4.8** e importe este diretório (`project.godot`).
2. Pressione **F5** para jogar desde a **Fase 1 (Portão da Arca)** até os finais da **Fase 3**.
3. Se quiser testar direto o corte lateral animado, abra `scenes/phase2_ark/ark_scene.tscn` e pressione **F6** (ela popula 5 moradores automaticamente para teste rápido).

## Controles na Fase 2 (Corte Lateral)
* **Clique em qualquer sala** (ou teclas `1`–`4`): zoom suave na sala para ver os personagens e seus nomes.
* **Clique novamente na sala / `0` / `ESC` / botão `GERAL`**: volta à visão geral da Arca.

## Estrutura do Projeto
* `autoload/` — `GameState.gd` (estado entre fases e cálculo de finais), `EventBus.gd` e `AudioManager.gd` (SFX retrô sintetizados).
* `scripts/data/` — `ResidentData` e `ArkEvent`.
* `data/` — `CandidatesFactory` (10 candidatos iniciais) e `EventsFactory` (crises dinâmicas reagindo às tags de profissão, espiões e contaminados).
* `scenes/phase1_gate/` — Triagem no portão, retrato pixel-art animado (`PortraitView`), contador Geiger, dossiê político e interrogatório.
* `scenes/phase2_ark/` — Corte lateral (`ArkCrossSection`), moradores animados (`ResidentActor`), câmera com zoom (`ArkCamera`) e HUD de crises.
* `scenes/phase3_ending/` — Tela de abertura da Arca com 6 finais distintos.
