# Prévia da interface (desenho)

Desenha a interface nova por cima de uma foto borrada do jogo e tira fotos com o Playwright.
Não roda o Roblox: é só um desenho para mostrar como fica.

    python3 tools/previa-interface/gen.py /tmp/mock   # precisa de bg.png (foto do jogo) dentro de /tmp/mock
    node tools/previa-interface/shot.js /tmp/mock docs/previa-chamativo

Interface compacta (celular e computador), com as mesmas contas de `Hud.aplicarLayout`:

    python3 tools/previa-interface/compacta.py /tmp/mock2   # precisa de bg.png dentro de /tmp/mock2
    node tools/previa-interface/shot-compacta.js /tmp/mock2 /tmp/saida

Botão TREINAR some com menu aberto + janela de comandos de admin:

    python3 tools/previa-interface/admin.py /tmp/prevadm   # precisa de bg.png dentro de /tmp/prevadm
    node tools/previa-interface/shot-admin.js /tmp/prevadm /tmp/saida
