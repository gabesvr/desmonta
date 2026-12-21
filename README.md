# Desmonta!
Puzzle de peças para celular (Godot 4.7, modelos no Blender).

- Jogar no PC: `godot --path ~/desmonta`
- Gerar APK: `godot --headless --export-debug Android build/desmonta.apk`
- Instalar no celular (USB): `adb install -r build/desmonta.apk`
- Criar fases: editar a tabela `sp` em `tools/gen.cpp`, depois
  `g++ -O2 -std=c++20 -pthread tools/gen.cpp -o build/gen && ./build/gen 5 > levels/levels.json && tools/assets.sh --sem-icones && godot --headless --import`
- Testes: `godot --headless -s tests/run.gd` (regras) e `tools/shots.sh 1,2,3 home` (joga sozinho e salva capturas em `build/shots`)

`scripts/logic.gd` regras · `board.gd` tabuleiro 3D e animações · `main.gd` telas e fluxo · `jar.gd` pote · `crumbs.gd` caquinhos
