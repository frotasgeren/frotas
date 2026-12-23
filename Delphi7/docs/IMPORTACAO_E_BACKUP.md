# Importação e backup

## Carga inicial

Na primeira execução, os arquivos CSV de `dados/` são importados para as
tabelas Access recém-criadas. O ID autonumérico é gerado pelo banco e não deve
ser incluído ou gravado pela aplicação.

## Viagens

Há 15 valores não numéricos (`QUEBRADO` ou variações) nos campos `KmIni` e
`KmFim` da planilha de origem. A importação deixa vazio somente o campo
inválido, mantém os outros dados da linha e apresenta um resumo. Os detalhes
ficam em `dados\avisos_importacao_Viagens.txt`.

## Histórico de manutenção

Exporte para CSV as colunas C:I da aba `man`, preservando os cabeçalhos:
`Dia`, `Mes`, `Veiculo`, `Tipo de Manutencao`, `Manutencao`, `Causa` e `Valor`.
Informe o ano durante a importação, pois a planilha só informa dia e mês.

Registros repetidos para a mesma data, veículo, tipo, serviço e valor são
ignorados. Como a planilha não informa a liberação, os registros importados
são marcados como concluídos na data de entrada. Registros sem veículo
correspondente são preservados com o identificador da origem. Linhas inválidas
são descritas em `dados\ignorados_historico_manutencoes.txt`.

## PRIME

A importação automática do PRIME está desativada até que exista um arquivo de
exportação real e o mapeamento de campos seja confirmado. Não presuma formato,
ordem ou tipo de dados, nem importe um CSV arbitrário como exportação PRIME.

## Backup

O sistema cria backup automático diário ao iniciar e oferece a ação **Backup**
para uma cópia manual. Os arquivos ficam em `dados\backup\`. Armazene as cópias
em local protegido e confira periodicamente se podem ser abertas. As fotos
associadas aos veículos são copiadas para uma pasta com o mesmo nome do backup
e o sufixo `_veiculos`; mantenha essa pasta junto ao arquivo `.mdb`.

O ZIP de distribuição não contém o banco, as fotos nem os backups. Para testar
uma restauração, use uma cópia do banco, nunca a única cópia operacional.
