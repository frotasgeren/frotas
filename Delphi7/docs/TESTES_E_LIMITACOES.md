# Testes e limitações

## Roteiro de teste

Faça os testes em uma cópia do banco:

1. Abra veículos, motoristas, viagens, despesas e manutenções; teste busca,
   inclusão, edição, cancelamento e exclusão.
2. Tente salvar viagem sem veículo ou motorista: o sistema deve bloquear.
3. Informe km final menor que o inicial: deve avisar e permitir salvar.
4. Abra uma manutenção para um veículo e tente reservá-lo: a reserva deve ser
   bloqueada enquanto a manutenção estiver aberta.
5. Salve uma viagem sem horário de retorno: deve continuar como **Em viagem**.
6. Registre viagem de 100 km e abastecimento de 10 litros para o mesmo veículo
   e período; o consumo esperado é 10,00 km/l, desde que não haja viagens mais
   recentes elegíveis no histórico.
7. Teste os filtros de período e curso e confira a tabela impressa.
8. Teste impressão em papel e em PDF pelo navegador.
9. Teste backup e restauração somente em cópia do banco.
10. Em uma cópia de teste, tente excluir um veículo com viagem, despesa ou
    manutenção vinculada; a exclusão deve ser bloqueada. Confirme também que
    filtros e relatórios incluem registros em qualquer horário do último dia.
11. Em uma cópia de banco legado com viagem sem data prevista de retorno e
    registro sem data de referência, abra o painel e gere o relatório; a tela
    deve permanecer utilizável e o registro sem data não deve entrar no período.
12. Em ambiente de teste, simule falta de permissão ou espaço na pasta de
    backup; a aplicação deve informar a falha e não confirmar o backup como
    concluído.

## Limitações conhecidas

- Compilação e execução precisam ser confirmadas no Windows com Delphi 7, ADO
  e Jet 4.0; o ambiente de desenvolvimento Linux não executa o aplicativo.
- Sem exemplo real do PRIME, a importação não pode ser concluída.
- O Access em pasta compartilhada não fornece sincronização instantânea
  centralizada entre estações.
- As telas são criadas por código; não há arquivos `.dfm` editáveis pelo Form
  Designer.
- O corpo da autorização ainda precisa de homologação institucional.
- Este protótipo não está liberado para produção: o acesso inicial previsível,
  o hash MD5 com sal fixo, a ausência de controles suficientes de LGPD e as
  limitações de concorrência/recuperação do Access exigem resolução e
  homologação antes do uso com dados reais.
- O estado de segurança, privacidade e backup está descrito em
  [Status dos requisitos](STATUS_DOS_REQUISITOS.md); não declare conformidade
  ou prontidão para produção sem resolver as pendências aplicáveis.
