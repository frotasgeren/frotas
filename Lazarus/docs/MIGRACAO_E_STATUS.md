# Migracao para Lazarus e estado funcional

## Preservacao

- O sistema Delphi 7 e os arquivos CSV originais permanecem em `../Delphi7`.
- A aplicacao Lazarus usa um banco SQLite novo, separado do `.mdb`.
- Nao executar a nova aplicacao contra o unico banco operacional nem apagar
  arquivos do sistema anterior.
- As tabelas SQLite usam novas chaves estrangeiras e colunas normalizadas.
  A conversao dos dados deve ser feita por ferramenta de importacao revisada,
  com origem congelada/copiada, relatorio de linhas rejeitadas e comparacao
  independente de contagens, totais e relacionamentos.
- O hash MD5 legado nao pode ser convertido para PBKDF2 sem conhecer a senha.
  Todas as contas importadas devem receber redefinicao de senha; nenhum hash
  legado deve ser aceito como credencial PBKDF2.

## Funcionalidades do primeiro incremento

| Area | Estado |
| --- | --- |
| Projeto Lazarus/LCL e banco SQLite | Compila com Lazarus 3.0/FPC 3.2.2 em Linux GTK2 |
| Esquema com FKs, transacoes e upgrade sem perda de dados | Implementado; teste de upgrade v1 para v2 |
| Hash de senha PBKDF2 com OpenSSL | Implementado; requer `libcrypto` compatível |
| Configuracao inicial e login | Implementado; senha minima de 12 caracteres |
| Consulta e CRUD das 9 tabelas operacionais | Implementado no formulario compartilhado |
| Filtros de texto e painel inicial | Implementado |
| Regras de viagem, status e manutencao aberta | Implementacao inicial; precisa teste funcional |
| Administracao de usuarios | Implementada na interface; protecao do ultimo administrador ainda requer teste visual |
| Importacao dos CSVs reconhecidos | Implementada e testada em fixture CP1252; nao e migracao do Access/PRIME |
| Migracao Access/PRIME e backup/restore | Pendente; nao executar implicitamente |
| Relatorios, impressao e autorizacao formal | Pendente; botao de impressao provisoria removido |
| Paridade integral com Delphi 7/requisitos institucionais | Pendente |

## Validacao neste ambiente

Verificado neste incremento:

- `lazbuild --pcp=/tmp/frotas-lazarus-config --build-all Lazarus/Frotas.lpi`
  concluiu sem erros para Linux GTK2.
- `Lazarus/tests/test_core.lpr` passou em banco temporario: autenticacao e
  rejeicao de senha fraca, unicidade, foreign keys, consultas com joins,
  PBKDF2, CSV CP1252 com aspas e caracteres acentuados, decimais/datas
  brasileiras, relacionamento ausente reportado, reimportacao sem duplicar,
  upgrade de esquema preservando registro legado.
- Os testes nao cobrem fluxo visual de todos os formularios, regras de
  sobreposicao em interface, impressao, Access/PRIME nem restore de backup.
  Nenhum dado operacional foi usado.

A falta de um ambiente Windows nao impede compilar LCL GTK2 no Linux, mas o
executavel deve ser compilado separadamente para cada plataforma suportada.

Antes de implantacao: testar visualmente os formularios e permissoes,
implementar relatorios e backup/restore, rever requisitos LGPD e validar
regras/documentos com o setor. Faça a primeira conversao em copia do banco e
dos CSVs; compare contagens, totais e relacionamentos antes de qualquer corte.

## Alteracao de esquema

Esquema v2 acrescenta `vehicles.km_per_liter`. Na inicializacao, a aplicacao
inspeciona `vehicles` e executa `ALTER TABLE ... ADD COLUMN` somente se a coluna
nao existir; os registros existentes sao preservados. Ainda assim, mantenha
backup antes de atualizar uma base usada.
