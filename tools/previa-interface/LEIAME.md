# Prévia da interface (desenho)

Desenha a interface nova por cima de uma foto borrada do jogo e tira fotos com o Playwright.
Não roda o Roblox: é só um desenho para mostrar como fica.

    python3 tools/previa-interface/gen.py /tmp/mock   # precisa de bg.png (foto do jogo) dentro de /tmp/mock
    node tools/previa-interface/shot.js /tmp/mock docs/previa-chamativo
