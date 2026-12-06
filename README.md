# GymInHands (GIH)

Tire uma foto da ficha de treino da academia e o app monta o treino com explicações de cada exercício. Tudo roda **no próprio iPhone**, offline.

## Como funciona (MVP 0.1)

1. **Foto** da ficha (câmera ou galeria). Também dá para colar o texto ou usar a ficha de exemplo.
2. **OCR on-device** com o Vision (`pt-BR`, com o vocabulário do catálogo como dica).
3. **Interpretação**
   - **Regras** definem a estrutura: cada linha da ficha vira um bloco (aeróbico, exercício, bi-set). Dicionário de abreviações (HBC, Cad., ABT, Alt., Unil., 45…), regex de séries (`3x15`, `3x15+12`, `3XL5`) e "+" para bi-sets. Nada é inventado.
   - **IA local** (Apple Intelligence / Foundation Models, iOS 26+) só desempata trechos ambíguos, escolhendo entre até 5 opções do catálogo. Resposta fora das opções é descartada, e o item continua marcado para revisão.
4. **Correspondência com o catálogo** por similaridade (Levenshtein + tokens). A IA nunca gera instruções: o conteúdo vem do `exercises.json`, revisado.
5. **Tela de revisão**: itens com ⚠️ (confiança < 0,7) são para o usuário conferir.
6. **Treino**: blocos (aeróbico, bi-set), detalhes de cada exercício (preparação, execução, erros comuns) e marcação de séries.

## Estrutura

```
GymInHands/
  App/         ponto de entrada
  Models/      Exercise, WorkoutBlock, WorkoutPlan
  Catalog/     carregamento do exercises.json
  OCR/         Vision + agrupamento por linha
  Parsing/     abreviações, fuzzy matcher, parser por regras, IA local, PlanBuilder
  Storage/     PlanStore (JSON em Documents) e ImportViewModel
  Views/       Home, Revisão, Treino, Detalhe do exercício
  Resources/   exercises.json (36 exercícios)
```

O catálogo é gerado por `scripts/build_catalog.py` (edite lá e rode `python3 scripts/build_catalog.py GymInHands/Resources/exercises.json`).

## Build

Sem Mac: o workflow `.github/workflows/ios.yml` roda no GitHub Actions (macOS), gera o projeto com XcodeGen e publica um `GymInHands.ipa` **sem assinatura** como artefato, para instalar com SideStore / LiveContainer.

Com Mac: `brew install xcodegen && xcodegen generate && open GymInHands.xcodeproj`.

## Próximos passos

- Imagens/animações de execução por exercício (campo `symbol` hoje é um SF Symbol provisório)
- Recortar e corrigir a perspectiva da folha antes do OCR (VisionKit document scanner)
- Timer de descanso e histórico de cargas
- Versão Android (ML Kit para OCR + o mesmo catálogo JSON)
