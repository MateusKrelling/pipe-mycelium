# DEVLOG — Pipe Mycelium

Registro contínuo de entregas por marco (GDD Seção 6).

## [M1] Fundação do Projeto — Concluído
- Configurado `project.godot` (Godot 4.3, Forward Plus, Input Map completo e Singletons Autoload).
- Criado `.gitignore` ignorando `.godot/`, `.import/` e binários locais.
- Criados schemas JSON orientados a dados em `res://data/`: `fungi.json`, `recipes.json`, `enemies.json`, `upgrades.json` e `asset_manifest.json`.
- Implementados singletons autoload com tipagem estática obrigatória: `EventBus.gd`, `DataManager.gd`, `GameState.gd` e `SaveManager.gd`.

## [M2] Cena 2.5D & Movimentação Dual — Concluído
- Criada `ForestSurface.tscn` com `Camera3D` ortográfica inclinada a 40°, iluminação acolhedora e geometria 3D base.
- Implementados `PlayerInputController.gd`, `GnomeAI.gd` (FSM completa para Bosque e Poço) e `GnomeController.gd`.
- Criadas `Gnome.tscn` (billboard 2.5D via `SubViewport`) e `Main.tscn` com `MainController.gd`.

## [M3] Fazenda de Fungos & Crafting — Concluído
- Implementado `FarmPlot.gd` e `FarmPlot.tscn` com validação de tiers de água, crescimento com bônus manual (+20%), colheita e bioluminescência.
- Implementado `CraftingSystem.gd` e `CraftingStation.tscn` para produção de fumos de cachimbo, chás e poções alquímicas.
- Integrados canteiros e bancada em `ForestSurface.tscn`.

## [M4] O Poço e Sistema do Balde — Concluído
- Implementados `EnemyAI.gd`, `WellBucketSystem.gd`, `AquiferPool.gd` e `WellGenerator.gd`.
- Criadas `EnemyBase.tscn`, `RescueBucket.tscn`, `PulleyNPC.tscn` e `WellDungeon.tscn` com contraste atmosférico abissal.
- Ciclo completo do balde com alerta sonoro (`bucket_noise_alert`), tempo reduzível por upgrades, embarque e penalidade de derrota.

## [M5] Integração AutoAsset & Rigging — Concluído
- Gerados 33 assets PNG 32-bit transparentes com pivô centro-inferior (partes modulares do gnomo, 5 fungos em 4 estágios, 3 inimigos e ícone) registrados em `data/asset_manifest.json`.
- Montado `GnomeRig2D.tscn` com `Skeleton2D`/`Bone2D` completo (`Bone_Torso`, `Bone_Head`, `Bone_Hat`, `Bone_Beard`, braços, pernas e socket do cachimbo).
- Implementado `RigAnimator.gd` com as 7 animações MVP, balanço secundário e shader `hit_flash.gdshader`, integrado via `SubViewport` em `Gnome.tscn`.

## [M6] Persistência & Progresso Offline — Concluído
- Implementadas `HUD.tscn` (`HUDController.gd`), `CraftingMenu.tscn` (`CraftingMenuController.gd`) e `IdleRulesPanel.tscn` (`IdleRulesPanelController.gd`).
- Integrada `HUD.tscn` em `Main.tscn` com feedback de progresso offline, alertas do balde, alternância Idle/Manual, oficina, escambo e regras customizáveis da IA.
- Validada integridade referencial de todos os schemas JSON em `res://data/` e de todas as referências `res://` nas cenas e `project.godot`.

## Marcos Concluídos
- [x] M1: Fundação do Projeto
- [x] M2: Cena 2.5D & Movimentação Dual
- [x] M3: Fazenda de Fungos & Crafting
- [x] M4: O Poço e Sistema do Balde
- [x] M5: Integração AutoAsset & Rigging
- [x] M6: Persistência & Progresso Offline
