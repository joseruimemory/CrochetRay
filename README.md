# Crochet Ray (`Mk.IX · Rocket-Fin`)

Micro-app de macOS do **Arsenal Ray Guns** que transforma qualquer fotografia num padrão têxtil pronto a executar em **Crochet**, **Tear** ou **Bordado (Ponto Cruz)**.

## 3 Técnicas Autênticas
- **CROCHET (`Ponto Baixo` / `Filet`):** gráfico numerado de baixo para cima (`Carreira 1` na base), receita carreira-a-carreira (`←`/`→`), estimativa de metros de fio DK e simulação visual em pontos baixos de lã.
- **TEAR (`Tafetá`):** cartão de tear com urdidura e passadas de trama de baixo para cima (`Passada 1` na base), cálculo separado de **metros de fio de urdidura** e **metros de trama** por cor, e simulação visual em ponto de tafetá (por cima/por baixo alternado).
- **BORDAR (`Ponto Cruz`):** gráfico sobre tela **Aida 14 ct** com **setas vermelhas de centro**, **códigos DMC aproximados** e número de meadas de linha Mouliné (8 m · 2 fios), guia linha-a-linha e simulação de cruzes «×» sobre tecido Aida.

## Controlos
- **Modos:** `01 GRELHA` (PNG imprimível + receita `.txt` ao lado) · `02 MALHA` (simulação realista JPG).
- **Largura (`40P / 64P / 96P`)** e **Cores (`2C / 5C / 8C`)** na barra da câmara com limpeza automática de pontos soltos (*despeckle*).
- **Modo Pistola (`⌥⌘R`):** dispara directamente sobre imagens no Desktop e nos 4 modos do Finder (`1/2/3` técnica, `M` malha, `C` cores).

## Compilar
```bash
swift test
./Scripts/build-app.sh
```
