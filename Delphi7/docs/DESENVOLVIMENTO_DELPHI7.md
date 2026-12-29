# Desenvolvimento e compatibilidade Delphi 7

## Ambiente

- Projeto: `Frotas.dpr`.
- IDE/compilador: Delphi 7 (Object Pascal).
- Acesso ao banco: ADO com Microsoft Jet OLEDB 4.0.
- Componentes: VCL e componentes padrão instalados com Delphi 7.
- Fontes `.pas` e `.dpr`: ANSI/Windows-1252.

Abra `Frotas.dpr` na IDE, compile e execute em Windows. A primeira execução
cria o banco Access. A compilação nativa deve ser confirmada no Windows com
Delphi 7, ADO e Jet.

## Estrutura do projeto

Consulte também [Auditoria técnica e limites da revisão](AUDITORIA_TECNICA.md)
para o inventário de módulos, achados estáticos, alterações realizadas e
validações que dependem do ambiente Windows/Delphi 7.

| Caminho | Responsabilidade |
| --- | --- |
| `src/uDados.pas` | Banco Access, esquema, importações e persistência |
| `src/uMetricasFrota.pas` | Cálculo do consumo médio dos veículos |
| `src/uUtilitariosUI.pas` | Controles reutilizados e impressão HTML |
| `src/Forms/uFrmMenu.pas` | Navegação e abertura das telas |
| `src/Forms/uFrmCadastroBase.pas` | Cadastros, permissões CRUD e controles comuns |
| `src/Forms/uFrmPainel.pas` | Disponibilidade da frota e painel de manutenção |
| `src/Forms/uFrmRelatorio.pas` | Relatórios HTML |
| `src/Forms/uFrmImportacoes.pas` | Importação do histórico de manutenção |
| `dados/` | CSVs de carga inicial e dados em execução |

Cada cadastro tem uma classe e uma unit próprias em `src/Forms/`. O despacho
de abertura está em `TFrmMenu.AbrirCadastro`. Inclua novas units no `uses` do
menu e na lista do projeto `Frotas.dpr`.

## Editar as telas

1. Abra `Frotas.dpr` na IDE.
2. Abra a unit da tela em `src\Forms\`, por exemplo `uFrmViagens.pas`.
3. Edite a lógica específica nessa unit; regras e controles compartilhados
   ficam em `TFrmCadastroBase`.
4. Altere o menu em `uFrmMenu.pas` se precisar incluir ou reorganizar acessos.
5. Verifique as telas que compartilham a base após mudar comportamento comum.

Cada tela é um `TForm`, mas seus controles são construídos em tempo de
execução. **Não existem arquivos `.dfm`**: o Form Designer não exibe nem
permite arrastar esses controles. A edição é feita pelo Code Editor; migrar
para formulários visualmente editáveis exige uma etapa própria.

## Convenções de compatibilidade

- Não use `for-in`, generics ou métodos em records.
- Preserve os fontes em Windows-1252. Para acrescentar acentos sem regravar a
  codificação, use escapes de caractere, por exemplo `#231`.
- Não grave valores no campo autonumérico `ID`; o Access o gera.
- Valide texto antes de gravá-lo em campos numéricos.
- Valores inválidos de quilometragem da importação devem deixar o campo vazio,
  sem descartar os outros dados da viagem.

Para regras de dados e métricas, veja [Dados e regras técnicas](DADOS_E_REGRAS.md).
