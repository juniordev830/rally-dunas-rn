# Histórico de versões

## Não lançado
- Painel de corrida com fundo opaco de alto contraste, margens e quebra de linhas; teste automatizado de layout para cinco estados, sem alterar regras de corrida.
- HUD indica somente comandos disponíveis durante pausa, retomada e chegada, sem instruir ações bloqueadas.
- Recuperação com C no último checkpoint concluído ou na largada, mantendo tempo, progresso, trechos e recorde; bloqueada durante pausa ou chegada.
- Pausa automática ao perder foco da aplicação; retorno exige retomada explícita com P, sem alterar corrida concluída.

## 0.1.0 — protótipo local
- Pausa e retorno com P, sem avançar o relógio ou o carro durante a pausa.
- Bloqueio do movimento após a chegada.
- Leitura limitada e estrita dos recordes; arquivo inválido não é sobrescrito.
- Releitura de recorde atualizado e comparação na precisão de milissegundos.
- Pacote de fontes reproduzível, sem incluir motor ou assets externos.
