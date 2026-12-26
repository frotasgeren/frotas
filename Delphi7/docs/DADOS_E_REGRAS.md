# Dados e regras técnicas

## Esquema e migração

As definições de campos ficam no array `Specs`, em `src/uDados.pas`. Na
inicialização, `AtualizarEsquema` compara cada tabela existente com esse
esquema e acrescenta os campos ausentes via ADOX/Jet. Isso permite abrir bancos
já existentes com campos novos. O campo autonumérico `ID` não faz parte da
migração e nunca deve ser gravado pela aplicação.

O esquema inclui características e regularidade documental dos veículos,
identidade e habilitação dos motoristas, segundo telefone de oficina, dados de
execução das viagens e vínculo opcional de despesa com viagem, além do número
interno PRIME.

## Consumo médio

`src/uMetricasFrota.pas` recalcula `KmL` a partir de até cinco viagens elegíveis
mais recentes, excluindo canceladas e viagens sem odômetros válidos ou
distância positiva. O consumo é distância total dividida pelos litros totais
associados.

Abastecimentos são associados à placa e ao intervalo de datas da viagem. Como
despesas não guardam horário nem ID de viagem, esse vínculo é aproximado. Um
abastecimento não pode ser reutilizado; quando os períodos se sobrepõem, é
associado primeiro à viagem mais recente. Viagens sem abastecimento
correspondente não entram na amostra. Se não houver viagem elegível, o valor
cadastrado é mantido. Confira os lançamentos antes de usar a estimativa em
decisões administrativas.

## Atualização de odômetro e peças

Após salvar uma viagem com km final válido, o odômetro do veículo avança
somente se o valor for maior que o cadastrado. Uma manutenção só atualiza o
último km de troca quando possui data de liberação. Serviços identificados
como troca de pneus, óleo do motor, freios ou filtros atualizam o campo
correspondente; óleo de câmbio e diferencial não é tratado como óleo do motor.

## Relatórios financeiros

O relatório considera a receita registrada na viagem e despesas de
combustível, pedágio, multa e outros custos, além de manutenção. O custo por
km é calculado como despesas mais manutenção divididas pelos quilômetros
válidos do período. É uma visão gerencial e não substitui conferência contábil.

## Importações

- A carga inicial usa os CSVs em `dados/`; as colunas `ID` são ignoradas.
- Valores não numéricos em campos de km ficam em branco sem descartar a viagem.
- A importação do histórico aceita as colunas C:I da aba `man` em CSV e solicita
  o ano. Registros duplicados são ignorados.
- PRIME permanece desativado até haver um arquivo de exportação real para
  confirmar o mapeamento. Não presuma cabeçalhos ou tipos.

Procedimentos de uso e arquivos de log estão em
[Importação e backup](IMPORTACAO_E_BACKUP.md).
