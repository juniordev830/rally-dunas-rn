# Rally Dunas RN

**Navegação** · [Jogo em Godot](#jogo-em-godot) · [Núcleo Python e planejamento](#núcleo-python-e-planejamento) · [Código e estudo](docs/ENGENHARIA_REVERSA.md)

## Jogo em Godot

**Estado:** versão de fontes 0.1.0, MVP experimental de rally 3D em **Godot 4**, inspirado visualmente nas paisagens de dunas do Rio Grande do Norte (não é reprodução cartográfica real).

### Mecânicas
- Veículo estilizado com aceleração, marcha a ré, atrito e direção arcade.
- Terreno de dunas gerado por funções matemáticas, iluminação de deserto e rochas decorativas.
- Cinco checkpoints sequenciais; o desafio é passar por eles na ordem.
- Câmera perseguidora, velocidade estimada em km/h e cronômetro.

### Controles
- **W / seta para cima:** acelerar.
- **S / seta para baixo:** frear e dar ré.
- **A/D / setas esquerda-direita:** virar.
- **P:** pausar/continuar sem avançar o relógio ou mover o carro. Ao trocar de aplicativo ou perder o foco da aplicação, a corrida pausa automaticamente; voltar ao jogo não retoma o tempo até pressionar **P**.
- **C:** recuperar o carro no último checkpoint concluído (ou na largada), voltado ao próximo portal, com velocidade zerada. O cronômetro, os trechos e o progresso são mantidos; o recorde não é alterado. Disponível apenas durante a corrida ativa.
- **R:** reiniciar a corrida. Segurar a tecla não recarrega a pista repetidamente; solte e pressione novamente para outro reinício.

### Como executar
1. Instale Godot 4.2+ (versão GDScript).
2. Abra `project.godot` e pressione F5.

### Verificações
```bash
godot --headless --path . --script tests/test_driving_rules.gd
godot --headless --path . --script tests/test_scene_start.gd
godot --headless --path . --script tests/test_restart_input.gd
godot --headless --path . --script tests/test_record_scene.gd
godot --headless --path . --script tests/test_record_integrity.gd
godot --headless --path . --script tests/test_pause_scene.gd
godot --headless --path . --script tests/test_hud_layout.gd
```

O teste de entrada verifica também a recuperação com C, incluindo a largada, o último checkpoint concluído, preservação do cronômetro e estados de pausa/chegada. O teste de cena verifica a inicialização em checkout limpo e confirma que o destaque muda ao cruzar cada checkpoint, sem precisar abrir o editor. O teste de pausa simula notificações de perda e retorno de foco, verificando que o relógio e a física só voltam após P e que uma corrida concluída não é alterada. Também confere as instruções do HUD nas fases ativa, pausada, retomada e finalizada. O HUD possui fundo escuro opaco, margem interna e quebra de linhas, com tamanho de fonte de 18 a 24 unidades do canvas ajustado à altura medida pelo motor, para que o texto não dependa da cor do céu ou das dunas. O teste de layout verifica a razão de contraste de pelo menos 7:1 e os limites do texto no canvas lógico de 1280 × 720 em cinco estados (ativo, pausa, chegada, novo recorde e falha de gravação). Trata-se de verificação automatizada da geometria da interface, não de validação de pixels, leitor de tela ou janela real.

### Limitações
Não há física de pneus realista, colisão de rochas, múltiplos carros, áudio, savegame, pista de competição oficial ou mapas geográficos reais. Os visuais são gerados por código e ainda precisam de validação na janela do editor. O projeto é uma demonstração de programação gráfica e simulação.


### Medalhas e tempo por trecho (novo)

A corrida agora informa o tempo gasto desde o checkpoint anterior. Ao completar os cinco checkpoints em ordem, o jogador recebe uma medalha conforme o tempo total: **ouro até 55 segundos**, **prata até 90 segundos** e **bronze acima disso**. Os limites são metas de um jogo, não classificações oficiais de rally.

A classificação e o cálculo de tempo por trecho estão isolados em `scripts/driving_rules.gd`, com testes de valores de fronteira e entradas inválidas. Os tempos por trecho reiniciam ao pressionar **R**; o recorde pessoal concluído permanece salvo.

### Recorde pessoal salvo entre partidas

Ao concluir os cinco checkpoints, o jogo compara seu tempo com o recorde salvo anteriormente. Se for sua primeira conclusão ou um tempo melhor, o novo recorde é gravado em `user://rally_best_time.txt`, no diretório de dados do Godot para este projeto. O HUD mostra `RECORDE PESSOAL` mesmo depois de reiniciar o jogo.

O tempo só é registrado ao concluir a corrida. Empates, tempos inválidos e tentativas mais lentas não substituem o recorde. Os critérios são testados em `tests/test_driving_rules.gd`. O HUD só anuncia novo recorde após salvar. A comparação usa milissegundos, preserva o arquivo inválido (até 128 bytes aceitos, somente números positivos finitos) e relê o melhor tempo salvo antes de concluir. Gravações exatamente simultâneas não são transacionais. Se o arquivo estiver inválido, faça cópia e revise manualmente antes de removê-lo. Após a chegada, o movimento permanece congelado até reiniciar. Se a gravação local falhar, a chegada continua válida e o recorde anterior é mantido, sem apagar o arquivo anterior para tentar substituí-lo. O teste de cena no Linux usa apenas um diretório de dados fictício.

#### Navegação até os portais

O HUD agora apresenta a **distância ao próximo checkpoint** e indica se ele fica à frente, atrás, à esquerda ou à direita **em relação ao sentido atual do carro**. O portal ativo aparece em turquesa; ao cruzá-lo, o destaque passa ao próximo e desaparece na chegada.

Ao superar um tempo previamente salvo, a chegada exibe **NOVO RECORDE PESSOAL!**. Uma partida mais lenta mantém o recorde anterior. A orientação entre carro e checkpoint é testada sem exigir renderização 3D.

<!-- mapa-arquitetura: referencia-2026-12-17 -->
## Mapa de arquitetura

```mermaid
flowchart TD
    subgraph MAPA["Fluxo do projeto"]
        subgraph GAME["Protótipo 3D · Godot"]
            scene("Cena de entrada<br/>scenes/main.tscn")
            rally("Terreno, câmera, portais, HUD com fundo e quebra<br/>scripts/rally.gd")
            car("Veículo e controles arcade<br/>scripts/car.gd")
            scene -->|"instancia o controlador"| rally
            rally -->|"cria, recupera (C), pausa (P ou perda de foco) e encerra física"| car
        end
        subgraph RULES["Regras e persistência"]
            rules("Velocidade, medalhas e portais<br/>scripts/driving_rules.gd")
            data[("Recorde pessoal<br/>user://rally_best_time.txt")]
        end
        subgraph SIM["Simulação independente · Python"]
            core("Veículo e corrida determinística<br/>core.py")
            tests("Testes da simulação<br/>tests/test_core.py")
            tests -->|"verificam as regras do núcleo"| core
        end
        rally -->|"classifica tempos e detecta portais"| rules
        car -->|"calcula aceleração e limites"| rules
        rally -->|"valida, relê e grava temporário"| data

    end
    classDef game fill:#E0EDFA,stroke:#49678B,color:#162C41
    classDef logic fill:#DCEDE6,stroke:#456A56,color:#15382B
    classDef sim fill:#F4E8D4,stroke:#806746,color:#392913
    class scene,rally,car game
    class rules,data logic
    class core,tests sim
    style MAPA fill:#e4e8fb,stroke:#9b8cba,color:#232642
    style GAME fill:#eef3ff,stroke:#8b80ad,color:#222440
    style RULES fill:#e9f4ef,stroke:#8b80ad,color:#222440
    style SIM fill:#faf0e5,stroke:#8b80ad,color:#222440
```

Código: [cena Godot](scenes/main.tscn) · [controlador da corrida](scripts/rally.gd) · [carro](scripts/car.gd) · [regras arcade](scripts/driving_rules.gd) · [simulação Python](core.py) · [testes Python](tests/test_core.py).

O núcleo Python não é carregado pelo jogo Godot. O arquivo de recorde fica no diretório de dados do Godot, fora da árvore do repositório.

## Núcleo Python e planejamento

### Primeira pista de teste

Construir um circuito curto com terreno estilizado, veículo demonstrativo, linha de largada e chegada. O primeiro objetivo é completar uma volta com cronômetro estável, sem simular condução real ou percursos protegidos.

### Regras previstas

- Veículo responde a acelerar, frear e esterçar com limites definidos.
- Cronômetro começa na largada e termina na chegada, sem contar voltas não concluídas.
- Sair da pista aplica penalidade configurável ou reinicia checkpoint.
- Checkpoints devem ser percorridos na ordem antes de validar a volta.
- Reiniciar deve restaurar carro, câmera e tempo inicial.

### Critérios de aceitação

1. Jogador completa circuito de teste com controles de teclado.
2. Pular checkpoint não valida chegada.
3. Recuperar o carro preso ou fora do terreno com C sem perder checkpoints ou tempo.
4. Cronômetro não avança quando a partida está pausada.
5. O desempenho é medido em hardware definido e sem assets não licenciados.

### Etapas de produção

- [ ] Escolher engine, versão e modelo de controle.
- [ ] Criar domínio de checkpoint e cronometragem com testes.
- [ ] Construir pequeno terreno fictício e veículo provisório.
- [ ] Implementar HUD e reinício de corrida.
- [ ] Capturar gameplay real e escrever instruções de build para PC.

Usar referências visuais autorizadas e evitar representar áreas sensíveis como pistas liberadas para veículos.

### Testes do núcleo Python

Veículo cinemático 2D, passagem obrigatória por checkpoints, cronometragem, pausa e reinício. Os checkpoints são índices inteiros a partir de zero. Um índice fora do circuito é rejeitado e não invalida a chegada após o último checkpoint.

O arquivo `core.py` contém a implementação executável em Python 3.11+ e `tests/test_core.py` cobre regras, entradas inválidas e repetibilidade. O núcleo Python roda de forma independente da versão visual.

Para executar a demonstração:

```bash
python core.py
```

Para verificar o comportamento:

```bash
python -m unittest discover -s tests -p 'test_*.py' -v
```

O GitHub Actions executa a suíte em cada PR. A lista de tarefas do roteiro acima descreve o objetivo completo do jogo e não deve ser interpretada como pronto para publicação.

## Código e roteiro de estudo

Como testaria que um checkpoint visitado fora da ordem não antecipa a chegada? O [guia de engenharia reversa](docs/ENGENHARIA_REVERSA.md) reúne o mapa dos módulos e uma pergunta técnica baseada no projeto.

Mantido por [João Junior](https://github.com/juniordev830).

## Pacote de fontes local

    python -m unittest discover -s tests -v
    python tools/build_source_release.py rally-dunas-rn-0.1.0.zip

O ZIP MIT contém somente fontes, cenas geométricas, testes, documentação e SHA256SUMS.
Duas construções na mesma revisão produzem bytes idênticos. O teste extrai e executa
a demonstração Python em pasta separada. O arquivo de saída é novo (não sobrescreve).
Instale Godot 4 separadamente para abrir a cena; não há motor, áudio ou assets
externos no pacote. Preserve o ZIP anterior e uma cópia do recorde para eventual
retorno de versão. A distribuição de executável e validação gráfica e em dispositivo
real ainda não foram realizadas.
