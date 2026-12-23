# Guia do desenvolvedor

## Ambiente e compilação

- Projeto: `Frotas.dpr`.
- IDE/compilador: Delphi 7 (Object Pascal).
- Acesso ao banco: ADO com Microsoft Jet OLEDB 4.0.
- Não requer pacotes de componentes de terceiros.
- Mantenha os fontes `.pas` e `.dpr` em ANSI/Windows-1252. Delphi 7 não
  interpreta fontes UTF-8 como as versões modernas.

Abra `Frotas.dpr` no Delphi 7, compile e execute em Windows. A primeira
execução cria o banco Access. O ambiente Linux usado para alterações não
dispõe do compilador Delphi 7, ADO nem Jet; portanto, a compilação nativa deve
ser confirmada no Windows.

## Organização

| Caminho | Responsabilidade |
| --- | --- |
| `src/uDados.pas` | Banco Access, tabelas, importações e regras de persistência |
| `src/uFleetMetrics.pas` | Cálculo do consumo médio dos veículos |
| `src/uUIUtils.pas` | Controles e utilitários de interface/impressão |
| `imagens/` | Brasão, marcas em PNG dos impressos e bitmaps usados pelo menu |
| `src/Forms/uFrmMenu.pas` | Login após autenticação, navegação e despacho das telas |
| `src/Forms/uFrmCadastroBase.pas` | Cadastros, lista lateral, criação de controles e gravação dos campos |
| `src/Forms/uFrmPainel.pas` | Disponibilidade da frota e painel de manutenção |
| `src/Forms/uFrmRelatorio.pas` | Relatórios HTML |
| `src/Forms/uFrmImportacoes.pas` | Importação de CSV |
| `dados/` | CSVs fornecidos para carga inicial |

## Uma unit por tela

As telas de cadastro possuem units próprias. Cada função `Abrir...` instancia
a classe da tela e encaminha a tabela correta para o comportamento
compartilhado:

| Tela | Classe / unit | Índice da tabela |
| --- | --- | ---: |
| Veículos | `TFrmVeiculos` / `uFrmVeiculos.pas` | 0 |
| Motoristas | `TFrmMotoristas` / `uFrmMotoristas.pas` | 1 |
| Oficinas | `TFrmOficinas` / `uFrmOficinas.pas` | 2 |
| Postos | `TFrmPostos` / `uFrmPostos.pas` | 3 |
| Serviços | `TFrmServicos` / `uFrmServicos.pas` | 4 |
| Causas | `TFrmCausas` / `uFrmCausas.pas` | 5 |
| Viagens | `TFrmViagens` / `uFrmViagens.pas` | 6 |
| Despesas | `TFrmDespesas` / `uFrmDespesas.pas` | 7 |
| Manutenções | `TFrmManutencoes` / `uFrmManutencoes.pas` | 8 |
| Usuários | `TFrmUsuarios` / `uFrmUsuarios.pas` | 9 |
| Permissões | `TFrmPermissoes` / `uFrmPermissoes.pas` | 10 |
| Auditoria | `TFrmAuditoria` / `uFrmAuditoria.pas` | 11 |

O despacho dos botões está em `TFrmMenu.AbrirCadastro`, em
`src/Forms/uFrmMenu.pas`. Ao criar uma nova unit, inclua-a no `uses` do menu e
na lista de units de `Frotas.dpr`.

## Atualização do banco

As definições de campos ficam no array `Specs`, em `uDados.pas`. Na inicialização,
`AtualizarEsquema` compara cada tabela existente com esse esquema e adiciona
campos ausentes via ADOX/Jet antes de abrir os datasets; assim, os campos novos
também ficam disponíveis em bancos já criados. Campos autonuméricos `ID` não
fazem parte da migração e nunca devem ser gravados pelo aplicativo.

Os campos adicionais da frota acompanham a planilha: características e
regularidade documental do veículo, identidade/categoria de habilitação do
motorista, segundo telefone da oficina, carga/receita/observações e vínculo
opcional entre despesa e viagem, além do número interno PRIME. O painel calcula
alertas de troca para óleo, pneus, freios e filtros. O odômetro atual avança após salvar uma viagem com
quilometragem final maior que a inicial e que o valor cadastrado. Atualizações
de peças só ocorrem em manutenções liberadas; o óleo do câmbio/diferencial não
é tratado como óleo do motor.

O relatório financeiro considera receita registrada na viagem, despesas de
combustível/pedágio/multa/outros e manutenção. Custo por km é despesas mais
manutenção divididas pelos quilômetros válidos. A conta é uma visão gerencial,
não substitui conferência contábil.

## Editar no Delphi 7

1. Abra `Frotas.dpr` na IDE.
2. Abra a unit da tela em `src\Forms\`, por exemplo
   `uFrmViagens.pas`.
3. Para alterar a lógica ou acrescentar comportamento específico, edite essa
   classe. `TFrmCadastroBase.Build` é `protected virtual`; uma tela pode
   sobrescrevê-lo, chamar `inherited Build` e então complementar sua montagem.
4. Para alterar o layout ou comportamento comum a todos os cadastros, edite
   `TFrmCadastroBase` e teste as telas que compartilham essa base.
5. Ajuste os textos e a associação dos botões em `uFrmMenu.pas` quando
   necessário.

### Limite do designer visual

Cada tela é um `TForm` próprio, mas os formulários atuais são montados por
código em tempo de execução. **Não existem arquivos `.dfm`**; portanto, o
Form Designer do Delphi não exibe os controles criados por `Build` e não é
possível arrastá-los ou editá-los pelo Object Inspector. A edição é feita pelo
Code Editor, nas units separadas. A conversão para formulários DFM editáveis
visualmente exige uma etapa própria de migração do layout.

## Compatibilidade e codificação

- Use recursos compatíveis com Delphi 7; não use `for-in`, generics ou métodos
  em records.
- Preserve os `.pas` e `.dpr` em Windows-1252. Para acrescentar letras
  acentuadas em strings de interface sem regravar o arquivo, pode-se usar
  escapes de caractere, por exemplo `#231`.
- Não grave valores nos campos autonuméricos `ID`; o Access os gera.
- Valide texto antes de gravá-lo em campo numérico. Dados inválidos de
  quilometragem da importação de viagens devem deixar o campo em branco sem
  descartar o restante da linha.

## Consumo médio

`uFleetMetrics.pas` recalcula `KmL` a partir de até cinco viagens elegíveis
recentes, excluindo canceladas e viagens sem distância positiva/odômetros
válidos. Abastecimentos são relacionados à placa e ao intervalo de datas da
viagem; o cálculo é distância total dividida por litros totais. Como a despesa
não tem horário nem ID da viagem, o vínculo é aproximado. Abastecimentos não
podem ser reutilizados e, em intervalos sobrepostos, são vinculados primeiro
à viagem mais recente. Não altere essa regra sem ajustar a documentação e
validar com a planilha operacional.

## Importações

- **Viagens:** valores como `QUEBRADO` em `KmIni`/`KmFim` não são convertidos
  em zero nem texto; o campo inválido fica vazio e a linha é mantida, com
  detalhes em `dados\avisos_importacao_Viagens.txt`.
- **Histórico de manutenção:** recebe CSV das colunas C:I da aba `man` e
  solicita o ano, ausente na planilha.
- **PRIME:** permanece sem implementação ativa até receber uma amostra real
  exportada pelo PRIME. Não presumir nomes, ordem de colunas ou tipos.

## Impressão

Autorização de saída, relatórios e tabelas são produzidos em HTML e dependem do
navegador para imprimir ou salvar como PDF. O cabeçalho reproduz a identificação
institucional do PDF de referência e usa o brasão nele fornecido em
`imagens/brasao-republica.jpg`; mantenha esse caminho relativo ao diretório
`dados`, onde os HTMLs são gerados. As marcas de rodapé são `logo-ifbaiano.png`
(portal oficial do IF Baiano) e o ícone de veículo da planilha, identificado
como Setor de Transportes. O corpo da autorização é um modelo do sistema e
deve ser conferido pelo setor contra o formulário institucional aprovado antes
de uso oficial.

## Empacotamento

Na raiz do repositório, execute:

```sh
./empacotar_delphi7.sh
```

O arquivo `dist/Frotas_Delphi7.zip` contém o projeto e os dados iniciais, mas
exclui banco Access, backups, executáveis e unidades compiladas.
