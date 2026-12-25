# Confirmar o recorde somente após salvar

- Uma chegada candidata a recorde grava um temporário ao lado do arquivo
  definitivo e só substitui o registro após a gravação sem erro.
- Em falha, preserve o recorde anterior e o resultado da corrida. O HUD
  não anuncia novo recorde; informa que não foi possível salvá-lo.
- Uma gravação bem-sucedida atualiza o HUD e pode ser lida por nova cena.
- O formato continua em segundos com três casas. Compare com a mesma precisão da gravação, sem anunciar empate como novo recorde.
- A gravação de cada instância usa um temporário próprio; releia o recorde imediatamente antes de decidir pela gravação, preservando um tempo melhor já concluído. Não há transação entre gravações simultâneas.

- Leia no máximo 129 bytes e recuse texto não numérico, inválido ou maior que 128 bytes. Preserve o arquivo inválido para recuperação manual.
