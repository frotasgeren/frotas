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
| Projeto Lazarus/LCL e banco SQLite | Implementado; build precisa ser validado |
| Esquema com FKs e transacoes | Implementado |
| Hash de senha PBKDF2 com OpenSSL | Implementado; requer `libcrypto` compatível |
| Configuracao da primeira conta e login | Implementado |
| Consulta e CRUD das 9 tabelas operacionais | Implementado no formulario compartilhado |
| Filtros de texto e painel inicial | Implementado |
| Regras de viagem, status e manutencao aberta | Implementacao inicial; precisa teste funcional |
| Administracao de usuarios/permissoes | Pendente |
| Migracao CSV/Access, PRIME, backup | Pendente; nao executar implicitamente |
| Relatorios, impressao e autorizacao formal | Pendente |
| Paridade integral com Delphi 7/requisitos institucionais | Pendente |

## Validacao neste ambiente

Os testes devem incluir compilacao Lazarus, login/setup e senha incorreta,
restricoes de chaves estrangeiras, CRUD de cada modulo, casos limite de
viagem/manutencao e execucao com banco vazio. A falta de um ambiente Windows
nao impede compilar LCL GTK2 no Linux, mas o executavel deve ser compilado
separadamente para cada plataforma suportada.

Antes de implantacao: completar administracao de usuarios, testar restauracao
de backup, rever requisitos LGPD e validar regras/documentos com o setor.
