# Tesouros do Brasil (Godot 4.5)

- `scripts/motor.gd`: regras do jogo, sem desenho
- `scripts/fases.gd`: fases montadas à mão e gerador das próximas
- `scripts/tabuleiro.gd`: dedo, animações e efeitos
- `scripts/main.gd`: telas, expedição, loja de ajudas e progresso salvo
- `scripts/sons.gd`: sons criados por código

Abrir: importe o `project.godot` no Godot 4.5 e aperte F5.
APK: Projeto > Exportar > Android, ou pelo GitHub Actions (`.github/workflows/apk.yml`).
Testes: `python3 ferramentas/confere.py` (regras) e `godot --headless -s tests/teste.gd` (jogo).

`teste.keystore` serve só para APK de teste. Para a Play Store, crie outra chave e não a coloque aqui.
Fonte Poppins: licença SIL Open Font License 1.1.
