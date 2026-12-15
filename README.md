# Crochet Ray (`Mk.IX · Rocket-Fin`)

Micro-app de macOS do **Arsenal Ray Guns** que transforma qualquer fotografia num padrão pronto a tecer em crochet (*tapestry crochet*, *C2C* ou *filet crochet*).

## Funcionalidades
- **Quantização limpa para novelos reais:** redução perceptual k-means++ para **2 cores (Filet)**, **5 cores** ou **8 cores** com limpeza automática de pontos isolados (*despeckle*) e nomes de fios em português.
- **Modo `01 GRELHA`:** gera um gráfico de crochet em alta resolução numerado **de baixo para cima** (carreira 1 em baixo), grelha reforçada a cada 5 e 10 pontos, símbolos geométricos legíveis mesmo impresso a P&B, legenda de novelos com contagem exacta de pontos e metros aproximados de fio — e grava automaticamente a **receita escrita carreira-a-carreira (`.txt`)** com sentido alternado (`←` / `→`).
- **Modo `02 MALHA`:** simulação visual realista em pontos baixos de lã torcida para ver como a peça vai ficar antes de começar.
- **3 larguras de malha:** `40 PTS` (pequeno / porta-copos), `64 PTS` (médio / almofada) e `96 PTS` (grande / manta).
- **Modo Pistola (`⌥⌘R`):** dispara directamente sobre imagens no Desktop e nos 4 modos do Finder.

## Compilar
```bash
swift test
./Scripts/build-app.sh
```
