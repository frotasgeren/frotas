# Sistema de Controle de Frotas - Lazarus

Nova aplicacao desktop escrita em Free Pascal/Lazarus LCL. O codigo Delphi 7
continua preservado em `../Delphi7`; nenhum banco ou CSV legado e alterado.

## Requisitos para compilar

- Lazarus 3.0 ou posterior com LCL.
- Free Pascal 3.2.2 ou posterior.
- SQLite 3.
- OpenSSL 3 (`libcrypto`) para PBKDF2-HMAC-SHA-256 e sal aleatorio.

Abra `Frotas.lpi` no Lazarus ou execute `lazbuild Frotas.lpi`. A primeira
execucao cria `frotas.sqlite3` na pasta de configuracao do usuario e solicita
criar a primeira conta administradora. Senhas tem minimo de 12 caracteres e
sao guardadas com PBKDF2-HMAC-SHA-256, 210.000 iteracoes e sal criptografico.

## Modulos presentes

- Login e criacao inicial do administrador.
- Painel resumido e listagem de veiculos.
- Consulta, pesquisa e CRUD generico para veiculos, motoristas, oficinas,
  postos, servicos, causas, viagens, despesas e manutencoes.
- Chaves estrangeiras, restricoes de dados e trilha de auditoria no SQLite.
- Validacoes iniciais de viagem, sobreposicao de horario, manutencao aberta,
  obrigatoriedade de campos e odometros.

## Estado do trabalho

Esta e uma reconstruicao incremental, nao uma declaracao de paridade completa
com o prototipo anterior. A administracao de usuarios, conversao dos CSVs
legados, importacao PRIME, relatorios/impressao, autorizacao institucional,
backup e testes de aceitacao ainda precisam ser concluidos. A importacao
automatica nao roda na inicializacao para evitar duplicar ou corromper dados.
Consulte [MIGRACAO_E_STATUS.md](docs/MIGRACAO_E_STATUS.md).

SQLite e apropriado para uma instalacao desktop local ou uma instancia
controlada por computador. Nao compartilhe diretamente o arquivo SQLite por
pasta de rede para acesso concorrente; para varias estacoes, use um servidor
de banco e arquitetura cliente/servidor.
