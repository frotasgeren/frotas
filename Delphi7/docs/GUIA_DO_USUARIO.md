# Guia do usuário

Sistema de Controle de Frotas — IF Baiano, Campus Santa Inês.

## Acesso e início

1. Extraia o pacote em uma pasta local do Windows.
2. Execute o programa compilado ou abra `Frotas.dpr` no Delphi 7 e compile.
3. No primeiro início, o sistema cria `dados\frotas.mdb`.
4. O acesso inicial é `admin` / `admin`. Altere a senha na tela **Usuários**.

O programa requer Windows, ADO e Microsoft Jet OLEDB 4.0. Não é uma aplicação
web. Sem `frotas.ini`, usa o banco local. Para banco compartilhado, copie
`frotas.ini.exemplo` para `frotas.ini`, configure o caminho em `[db]` e
garanta permissão de gravação para os usuários.

## Navegação

- **Cadastros:** veículos, motoristas, oficinas, postos, serviços, causas e,
  para administradores, usuários e permissões.
- **Consultas:** viagens, despesas, manutenções e auditoria (esta última para
  administradores).
- **Visualização:** disponibilidade da frota, painel de manutenção e relatórios.
- **Ferramentas administrativas:** backup e importação do histórico de
  manutenção. A importação do PRIME só poderá ser ativada após validar um
  arquivo de exemplo real do sistema PRIME.

Cada tela tem uma classe e uma unit próprias. Os cadastros compartilham o
comportamento comum de inclusão, edição, busca e exclusão. Selecione um registro
e use **Editar** para alterá-lo; **Salvar** confirma a alteração e **Cancelar**
descarta as mudanças ainda não salvas. Os botões disponíveis dependem do nível
de acesso. O visual é montado
por código, não por arquivos `.dfm`; consulte o
[guia do desenvolvedor](GUIA_DO_DESENVOLVEDOR.md) para saber como editar as
telas no Delphi.

Nas telas de cadastro, a lista lateral mostra cada registro em duas linhas:
identificação em destaque, número do registro ao lado e informações de apoio,
como situação, data, veículo ou valor. O cabeçalho informa quantos resultados
foram encontrados; quando a busca ou os filtros não retornam itens, a lista
orienta a revisar os critérios.

## Regras importantes

- Uma viagem precisa de veículo e motorista.
- Quilometragem final menor que a inicial gera aviso, mas não impede salvar.
- Veículo em manutenção não pode ser reservado.
- Conflito de horário de veículo ou motorista gera aviso, mas não impede salvar.
- Viagem sem horário de retorno continua em andamento no painel.

## Disponibilidade e manutenção

O painel exibe a situação atual da frota e as viagens em andamento. O painel de
manutenção mostra ordens em aberto, histórico recente e informações de troca de
óleo, pneus, freios e filtros conforme os intervalos cadastrados para cada
veículo. A disponibilidade é atualizada ao abrir a tela e a cada 30 segundos;
como o sistema usa Access sem servidor, isso não equivale a uma atualização
central instantânea entre várias estações.

## Filtros por período

Nas telas de viagens, despesas e manutenções, informe as datas inicial e final
na faixa **Período** e selecione **Aplicar**. **Limpar** remove o filtro de
datas. Em viagens, o campo **Curso** permite restringir a consulta; ele pode ser
usado junto com o período. No relatório, escolha as datas inicial e final na
janela **Período do relatório**; os totais anuais e mensais respeitam esse
intervalo.

## Dados dos cadastros e viagens

O cadastro de veículos inclui tipo, marca, placa, modelo, combustível,
odômetro, cor, ano, situação de IPVA/seguro/kit gás e intervalos de troca de
óleo, pneus, freios e filtros. Motoristas incluem identidade e categorias de
habilitação; oficinas podem ter dois telefones.

Viagens registram carga, realização no prazo, receita e observações, além dos
dados de autorização e execução. Despesas podem ser associadas opcionalmente
ao número da viagem e guardar o número interno do PRIME para conferência. A
importação automática do PRIME continua aguardando um arquivo de exemplo.
Receita e custo por quilômetro são usados nos relatórios; o custo por
quilômetro é calculado como despesas e manutenção divididas pela quilometragem
válida no período. Ao salvar a execução com odômetros válidos, o odômetro atual
do veículo avança para o maior km final registrado.

Uma manutenção só atualiza o último km de troca quando possui data de
liberação. Serviços identificados como troca de pneus, óleo do motor, freios
ou filtros atualizam o intervalo correspondente; trocas de óleo de câmbio ou
diferencial não são confundidas com o óleo do motor.

## Consumo médio (km/l)

O sistema recalcula o campo de consumo do veículo ao iniciar e após salvar ou
excluir viagens e despesas. Usa até cinco viagens mais recentes com odômetros
válidos e distância positiva, desde que haja abastecimentos lançados para a
mesma placa. O cálculo é ponderado:

> soma das distâncias válidas ÷ soma dos litros associados às viagens.

São excluídas viagens canceladas. Abastecimentos são associados pelas datas
entre início e término da viagem, pois o modelo de despesa não contém hora nem
identificador da viagem. Um abastecimento não é contado duas vezes; se os
períodos se sobrepõem, é atribuído primeiro à viagem mais recente. Viagens sem
odômetro válido ou sem abastecimento correspondente não entram na amostra. Se
nenhuma viagem tiver abastecimento correspondente, o consumo cadastrado é
mantido. Portanto, o resultado é uma estimativa: confira os lançamentos antes
de usá-lo em decisões administrativas.

## Importação de dados

### Viagens

Na planilha de origem existem 15 valores não numéricos (`QUEBRADO` ou
variações) nos campos `KmIni` e `KmFim`. A importação não descarta a viagem:
deixa em branco apenas o campo inválido, importa os outros dados e apresenta
um resumo. Os detalhes são gravados em
`dados\avisos_importacao_Viagens.txt`.

### Histórico de manutenção

Exporte para CSV as colunas C:I da aba `man`, preservando os cabeçalhos:
`Dia`, `Mes`, `Veiculo`, `Tipo de Manutencao`, `Manutencao`, `Causa` e `Valor`.
Informe o ano durante a importação, pois a planilha só informa dia e mês.
Registros repetidos para a mesma data, veículo, tipo, serviço e valor são
ignorados. Como a planilha não informa a liberação, os registros importados
são marcados como concluídos na data de entrada. Registros sem veículo
correspondente são preservados com o identificador da origem.

### PRIME

O importador está intencionalmente desativado até receber um arquivo de
exportação real do PRIME. Não tente inferir o formato nem importar um CSV
arbitrário como se fosse uma exportação desse sistema.

## Impressão

Autorização de saída e relatórios são gerados como HTML para impressão, com
o cabeçalho do relatório institucional de referência: Serviço Público Federal,
Ministério da Educação, Secretaria de Educação Profissional e Tecnológica,
Instituto Federal de Educação, Ciência e Tecnologia Baiano - Campus Santa Inês
e Setor de Transportes. O brasão da República extraído do mesmo PDF acompanha
o cabeçalho. As marcas do IF Baiano e do Setor de Transportes aparecem no
canto inferior direito.
O relatório permite selecionar período e apresenta resultados anuais e
mensais, totais por veículo, receita, gastos, saldo, custo por km e barras
monocromáticas de comparação. A autorização contém os campos e linhas de
assinatura do sistema; o corpo do formulário ainda precisa ser conferido pelo
setor responsável contra o modelo institucional aprovado. No navegador,
escolha **Imprimir** e selecione uma impressora ou **Salvar como PDF**. O
projeto não gera PDF diretamente.
O cabeçalho não homologa o corpo do formulário: confirme a autorização com o
setor responsável antes de usá-la como documento oficial.

## Backup

O sistema cria backup automático diário e oferece a ação **Backup** para
gerar uma cópia manual. Armazene as cópias em local protegido e confira
periodicamente se podem ser abertas. O ZIP de distribuição não contém o banco
nem os backups.

## Roteiro de teste

Faça os testes em uma cópia do banco:

1. Abra veículos, motoristas, viagens, despesas e manutenções; teste busca,
   inclusão, edição e exclusão.
2. Tente salvar viagem sem veículo ou motorista: o sistema deve bloquear.
3. Informe km final menor que o inicial: deve avisar e permitir salvar.
4. Abra uma manutenção para um veículo e tente reservá-lo: a reserva deve ser
   bloqueada enquanto a manutenção estiver aberta.
5. Salve uma viagem sem horário de retorno: deve continuar como **Em viagem**.
6. Registre uma viagem de 100 km e abastecimento de 10 litros para o mesmo
   veículo e período; o consumo esperado é 10,00 km/l, desde que o histórico
   não contenha viagens mais recentes elegíveis.
7. Teste impressão em papel e em PDF pelo navegador.
8. Teste backup e restauração somente em cópia do banco.

## Limitações conhecidas

- Compilação e execução precisam ser verificadas em Windows com Delphi 7,
  ADO e Jet 4.0; o ambiente Linux não executa o aplicativo.
- Sem exemplo real do PRIME, não é possível implementar/importar seu formato.
- Não há arquivos `.dfm`: telas e componentes são criados por código.
- O cabeçalho de impressão é textual, pois não foi fornecido logotipo oficial.
