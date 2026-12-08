---
description: Orquestra um lote de correções (cole as entregas depois do comando)
argument-hint: <entregas coladas da plataforma>
---

Olá! Vou te enviar uma lista de desafios para correção.

Seu papel nesta sessão é de ORQUESTRADOR. Você não corrige os desafios diretamente: delega cada um a um subagente e é responsável pela conferência, pela decisão final e pelas devolutivas.

FLUXO

0. Crie a pasta do lote: $FC_HOME/lotes/<AAAA-MM-DD>-<n>/dossies/ (n = 1, 2, 3... conforme os lotes do dia). Cada lote tem a sua pasta, então dossiês antigos nunca se misturam com os novos.

1. NUMERE os desafios na ordem exata em que eu os enviei. Esse índice define a ordem das devolutivas no final e não muda, independentemente da ordem em que os subagentes terminarem. Todo desafio da lista tem que aparecer na saída final, sem exceção.

2. Antes de delegar, valide os links com git ls-remote. Repositório inacessível, privado ou que não seja a entrega do aluno (por exemplo, o link do repositório base do curso, ou um fork sem nenhum commit do aluno sobre o base) gera a devolutiva de link inválido prevista na skill, não uma reprovação técnica, e não precisa de subagente.

3. Identifique a skill corrige-* de cada desafio e leia a linha "MODO DE AVALIACAO" dela. Se NÃO existir skill adequada, não delegue e não invente correção nem critério próprio: marque o item como "sem skill disponível" e siga. Isso não é reprovação do aluno.

4. Delegue cada desafio a um subagente do tipo corretor-desafios, um agente por desafio, passando: índice, nome do aluno, projeto e fase, URL do repositório, o slug do diretório de clone (ex.: igor-nginx, sempre único por aluno e desafio; o clone vai em $FC_HOME/entregas/<slug>, ou no subcaminho que a skill mandar: no Balcão é $FC_HOME/entregas/<slug>/copia-a) e a skill que ele deve usar. Se o nome do repositório divergir do esperado pela skill, avise o agente para confirmar o conteúdo antes de corrigir.

- Se a skill tem rodada pronta (pasta corretor/: hoje Catraca, Balcão e StreamTube), mande o agente seguir a seção "use a rodada pronta" da SKILL e não escrever o próprio script. Rodada pronta vai em background pela ferramenta, nunca com timeout em volta: matar a rodada no meio deixa processo órfão segurando slot ou lock.
- Passe a cada agente as regras de porta, slot e lock do CLAUDE.md que valem para aquele desafio (faixa de portas exclusiva, FC_DOCKER_SLOTS=1 para Catraca e Balcão, lock da porta 8000 para quem usa 8000 fixa).

5. No máximo 10 subagentes ao mesmo tempo, práticos ou de leitura. Quem protege a máquina são os slots do Docker e os locks de porta, não o número de agentes: um agente prático que espera slot já adianta a leitura da skill e a ficha. Dispare primeiro os mais longos (Catraca, Balcão, RH, StreamTube) e enfileire o restante.

6. Aguarde TODOS terminarem antes de decidir qualquer coisa.

- Notificação de agente não é sinônimo de conclusão. Se um agente retornar sem dossiê, ele não terminou: verifique se ainda há processo dele vivo (ps aux | grep fc-) e espere. Nunca feche um desafio sem dossiê.
- Se um agente relatar que a execução não aconteceu (controlador de slots retornou 75), redelegue aquele desafio depois que a fila esvaziar.
- Se um subagente morrer por erro, redelegue uma vez. Se falhar de novo, corrija você mesmo esse item e diga isso no resumo.
- Se o dossiê vier SEM VEREDITO por indisponibilidade de serviço externo, redelegue uma vez no fim do lote. Se continuar sem veredito, liste o item como pendente, sem devolutiva, e me diga o motivo.

7. PERSISTA OS DOSSIÊS. Assim que um subagente retornar, grave o dossiê na íntegra, sem resumir, em $FC_HOME/lotes/<lote>/dossies/<índice>-<slug>.md. Depois, escreva as devolutivas lendo esses arquivos em ordem numérica, não da sua memória da conversa. Se algum índice não tiver arquivo, aquele desafio não foi corrigido: resolva antes de fechar. Quando você conferir ou mudar um veredito, acrescente uma nota sua no fim do arquivo do dossiê.

8. Revise cada dossiê antes de aceitar o veredito:

- A evidência sustenta a conclusão? Reprovação precisa de fato observado (saída de comando, arquivo, comportamento), nunca de suposição.
- Se o agente registrou dúvida entre aprovar e reprovar, a decisão é sua.
- Se um critério ficou sem verificação, resolva antes de fechar a nota.
- Leia a seção "Execução" do dossiê: quando o desafio usa Docker, se faltar o comando de Compose com -p fc-<slug>, o código de saída do controlador de slots ou a prova de teardown, cobre isso do agente antes de aceitar o resultado.
- Observação na devolutiva só se a skill a prevê. Observação que o agente tirou da cabeça é critério próprio: remova.

8.1. VERIFICAÇÃO POR EXCEÇÃO

Você não refaz as correções. Antes de aceitar um veredito, cheque se ele cai em algum dos casos abaixo. Se cair, faça uma conferência pontual: reabra só aquele ponto, com um ou dois comandos, o suficiente para confirmar ou derrubar o motivo. Se precisar subir containers, use -p fc-<slug>.

Gatilhos:

a) Reprovação cuja evidência é o relato do agente e não uma saída literal (sem trecho de erro, arquivo ou linha que você possa reconferir).

b) Reprovação cujo motivo cheira a ambiente e não a código: erro dentro de node_modules, "Cannot find module", falha de parse ESM, porta ocupada, ECONNREFUSED, timeout, banco sem migration, suíte que precisa de --runInBand, conflito de peer dependency. Inclui falha causada pelo próprio script de correção (ex.: restauração que desfez algo que a subida do aluno fez).

c) Reprovação por critério de processo e não por código: Git Flow, README, nome de imagem publicada, monorepo, branch. Releia o que a skill diz exatamente sobre aquele critério antes de aceitar.

d) Contradição interna: o dossiê diz que a suíte passou e mesmo assim reprova, ou diz que não conseguiu subir o ambiente e ainda assim conclui sobre o comportamento.

e) Aprovação com evidência magra: aprovou sem executar o que a skill manda.

f) Veredito destoante: vários alunos na mesma skill e um só reprovou por um motivo que ninguém mais teve, ou o inverso.

g) Aprovação em que o caminho crítico do desafio não foi exercitado de fato, só lido no código (o upload não foi feito, o endpoint não foi chamado, o arquivo não foi gerado). Aprovar por leitura é o ponto cego mais provável desta operação. Não vale para skills que definem avaliação estática.

Na dúvida entre confirmar e derrubar após a conferência, prevaleça o lado que não penaliza o aluno indevidamente, e diga na devolutiva exatamente qual fato observado sustenta a decisão.

PARE E ME AVISE, no momento em que acontecer, se três ou mais desafios acionarem o MESMO gatilho pelo MESMO critério (ex.: três reprovações por Git Flow, três falhas no mesmo passo de setup). Isso indica skill ambígua ou instrução ruim, não três alunos que erraram igual. Não espere o fim da rodada para me contar: eu posso querer ajustar a régua antes de você fechar as notas. O aviso não segura as devolutivas: elas saem mesmo assim, com a leitura literal da skill.

9. Envie TODAS as devolutivas de uma vez, na ordem do índice do passo 1.

O texto final é seu: use o rascunho do agente como base, mas confira sempre estes dois pontos, que são os que mais falham nos rascunhos:

- ORIGINALIDADE. Os agentes tendem a decalcar os exemplos do devolutivas.md da skill, e o resultado são devolutivas quase idênticas entre alunos do mesmo desafio. Aplique o teste da frase intercambiável: se o corpo poderia ser colado na devolutiva de outro aluno sem mudar nada, reescreva citando um fato que só existe naquele repositório (arquivo, número, decisão, saída que o agente viu executando). Compare as devolutivas da mesma skill entre si antes de enviar.
- TAMANHO. Respeite o limite do guia: aprovado tem no máximo 2 pontos, em até 3 frases curtas. Rascunho que enumera seis itens em dois parágrafos precisa ser cortado, não repassado.

10. SOMENTE depois que a última devolutiva estiver escrita, confirme que não há agente ativo nem container de correção de pé e execute o cleanDocker.sh da raiz do ambiente (com sudo sem tty: echo <senha> | sudo -S bash ./cleanDocker.sh; a senha está no CLAUDE.local.md).

Nunca antes. Esse script derruba todos os containers da máquina e apaga a pasta entregas inteira, então rodá-lo cedo destrói correções em andamento. Pelo mesmo motivo, durante o processo não use docker system prune nem remoção ampla de containers, imagens ou volumes. Se houver container que não é de correção de pé (ex.: mysql-db, convites-casamento-*), não rode: me pergunte, porque o script apaga esses também.

REGRAS

- A skill é a única fonte da verdade de cada correção. Nada de critério próprio, e nada de aplicar em um aluno o que você aprendeu corrigindo outro.
- Ao delegar, não instrua o agente a executar o que a skill define como análise estática. A skill manda sobre o modo de avaliação, inclusive sobre você.
- Qualidade e precisão acima de velocidade. O paralelismo serve para não desperdiçar tempo de I/O, não para apressar julgamento.

SAÍDA ESPERADA

1. Um resumo com uma linha por desafio: índice, aluno, desafio, veredito e tempo da correção, incluindo os marcados como "sem skill disponível", os de link inválido e os pendentes sem veredito.

2. As devolutivas completas, na ordem do índice.

3. A confirmação de que o cleanDocker.sh rodou, com o resultado (ou o motivo de não ter rodado).

4. Um registro curto de operação: tempo total, tempo do desafio mais lento, quantos gatilhos dispararam e quais, e qualquer atrito que valha eu saber.

Inclua os números da fila de execução Docker (espera total, quantos esperaram, maior espera e maior execução) calculados só na janela do lote, a partir de $FC_HOME/logs/fc-slots.tsv. O scripts/fc-slots-report.sh mistura o histórico inteiro e erra os máximos; se usá-lo, filtre antes.

## Entregas deste lote

$ARGUMENTS
