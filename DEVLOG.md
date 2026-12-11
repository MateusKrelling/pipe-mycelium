# DEVLOG — Pipe Mycelium

Registro contínuo de entregas por marco (GDD Seção 6).

## [M1] Fundação do Projeto — Concluído
- Configurado `project.godot` (Godot 4.3, Forward Plus, Input Map completo e Singletons Autoload).
- Criado `.gitignore` ignorando `.godot/`, `.import/` e binários locais.
- Criados schemas JSON orientados a dados em `res://data/`: `fungi.json`, `recipes.json`, `enemies.json`, `upgrades.json` e `asset_manifest.json`.
- Implementados singletons autoload com tipagem estática obrigatória: `EventBus.gd`, `DataManager.gd`, `GameState.gd` e `SaveManager.gd`.

## Próximos Marcos
- [ ] M2: Cena 2.5D & Movimentação Dual
- [ ] M3: Fazenda de Fungos & Crafting
- [ ] M4: O Poço e Sistema do Balde
- [ ] M5: Integração AutoAsset & Rigging
- [ ] M6: Persistência & Progresso Offline
