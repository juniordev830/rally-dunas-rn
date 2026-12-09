# Confirmar o recorde somente após salvar

- Uma chegada candidata a recorde grava um temporário ao lado do arquivo
  definitivo e só substitui o registro após a gravação sem erro.
- Em falha, preserve o recorde anterior e o resultado da corrida. O HUD
  não anuncia novo recorde; informa que não foi possível salvá-lo.
- Uma gravação bem-sucedida atualiza o HUD e pode ser lida por nova cena.
- Não altere regras de tempo, pontuação ou formato de recordes existentes.
- A gravação de cada instância usa um temporário próprio; não há coordenação de recordes entre instâncias do jogo.
