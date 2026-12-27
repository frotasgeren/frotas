# Operação do sistema

## Acesso e início

O programa requer Windows, ADO e Microsoft Jet OLEDB 4.0. Sem `frotas.ini`,
usa o banco local `dados\frotas.mdb`, criado na primeira execução. Para usar
um banco compartilhado, copie `frotas.ini.exemplo` para `frotas.ini`, ajuste o
caminho em `[db]` e garanta permissão de gravação aos usuários.

O acesso inicial é `admin` / `admin`; altere a senha na tela **Usuários**.
Consulte [Status dos requisitos](STATUS_DOS_REQUISITOS.md) antes de usar dados
pessoais ou declarar o sistema pronto para produção.

## Navegação

- **Cadastros:** veículos, motoristas, oficinas, postos, serviços e causas;
  usuários e permissões ficam disponíveis para administradores.
- **Consultas:** viagens, despesas e manutenções; auditoria fica disponível
  para administradores.
- **Visualização:** disponibilidade da frota, painel de manutenção e relatórios.
- **Ferramentas administrativas:** backup e importação do histórico de
  manutenção. A importação do PRIME aguarda um exemplo real.

## Consultar e editar registros

Pesquise pelo campo **Buscar** ou use os filtros disponíveis. A lista lateral
mostra o identificador, o número do registro e informações de contexto, como
situação, data, veículo, categoria ou valor. Selecione um registro para
consultá-lo.

Para alterar um registro existente, selecione-o e escolha **Editar**. Use
**Salvar** para confirmar ou **Cancelar** para descartar as mudanças não
salvas. **Novo** inicia um cadastro e **Excluir** remove o registro após
confirmação. As ações disponíveis respeitam o nível de acesso; vigilantes
podem alterar somente os campos operacionais permitidos de viagens.

## Regras de viagens

- Veículo, motorista e data inicial são obrigatórios.
- Quilometragem final menor que a inicial gera aviso, mas não impede salvar.
- Conflito de horário de veículo ou motorista gera aviso, mas não impede salvar.
- Veículo com manutenção em aberto não pode ser reservado.
- Sem horário de retorno, a viagem continua em andamento no painel.

## Filtros e painéis

Nas telas de viagens, despesas e manutenções, use a busca textual e os quatro
filtros próprios de cada operação. Viagens podem ser filtradas por veículo,
categoria, situação e curso; despesas por veículo, natureza (abastecimento,
pedágio, multa ou outros), combustível e posto; manutenções por veículo, tipo,
situação da ordem (em aberto/concluída) e oficina. A opção **(Não informado)**
permite localizar registros incompletos. Os filtros de seleção são aplicados
imediatamente e podem ser combinados com o período.

Para filtrar datas, informe o início e o fim e selecione **Aplicar**. As datas
são inclusivas, mesmo quando um registro armazena também o horário. **Limpar
filtros** remove a busca, o período e os filtros de seleção da tela. O relatório
gerencial tem seu próprio seletor de período.

**Imprimir tabela** apresenta os mesmos registros filtrados em uma tabela
simples, com cabeçalho discreto, linhas alternadas e valores numéricos
alinhados. A impressão é gerada pelo navegador; não é uma exportação para
arquivo `.xlsx`.

O painel exibe a situação da frota e as viagens em andamento. O painel de
manutenção mostra ordens em aberto, histórico recente e alertas de troca de
óleo, pneus, freios e filtros, conforme os intervalos cadastrados. A
disponibilidade é atualizada ao abrir a tela e a cada 30 segundos. Como o
sistema usa Access sem servidor, isso não equivale a uma atualização
instantânea central entre várias estações.

## Cadastros e cálculos

Veículos incluem tipo, marca, placa, modelo, combustível, odômetro, cor, ano,
situação de IPVA/seguro/kit gás e intervalos de troca. Motoristas incluem
identidade e categoria de habilitação; oficinas podem ter dois telefones.
Viagens registram execução, carga, receita e observações. Despesas podem ser
associadas a uma viagem e guardar o número interno PRIME para conferência.

Nos formulários, cada rótulo aparece acima do respectivo campo. No cadastro de
veículos, **Selecionar imagem** aceita JPG, JPEG e BMP; a foto é exibida em
miniatura proporcional na lista e em uma prévia no formulário. Os arquivos
ficam na pasta `veiculos` ao lado do banco Access, associados ao ID do veículo.
Em banco compartilhado, conceda aos usuários permissão de leitura e gravação
nessa pasta também.

Veículos com viagens, despesas ou manutenções vinculadas não podem ser
excluídos, para preservar o histórico operacional e financeiro.

O custo por quilômetro é despesas e manutenção divididas pela quilometragem
válida no período. Ao salvar execução com odômetros válidos, o odômetro do
veículo avança para o maior km final registrado. Para detalhes do cálculo de
consumo, veja [Dados e regras técnicas](DADOS_E_REGRAS.md).

Consulte também [Importação e backup](IMPORTACAO_E_BACKUP.md) e
[Relatórios e impressos](RELATORIOS_E_IMPRESSOS.md).
