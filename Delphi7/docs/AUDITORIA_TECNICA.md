# Auditoria técnica e limites da revisão

## Inventário verificado

- Projeto Delphi 7: `Frotas.dpr`; fontes Object Pascal em ANSI/Windows-1252.
- 22 arquivos `.pas`: 18 units de tela, três units de suporte (`uDados`,
  `uMetricasFrota`, `uUtilitariosUI`) e `uTelas`.
- As telas são construídas em tempo de execução; o repositório não contém
  `.dfm`, `.dproj`, `.bdsproj` nem unidades compiladas.
- Persistência local/compartilhada: Microsoft Access `.mdb` via ADO e Jet
  OLEDB 4.0; configuração opcional em `frotas.ini`.
- Esquema declarado em `src/uDados.pas`: Veiculos, Motoristas, Oficinas,
  Postos, Servicos, Causas, Viagens, Despesas, Manutencoes, Usuarios,
  Permissoes e Log. `ID` é autonumérico/PK; os vínculos operacionais são
  guardados como texto ou número e validados principalmente pela aplicação.
- Módulos de tela: login/menu; cadastros compartilhados; viagens, despesas e
  manutenções; importações; painéis; relatórios/impressos; usuários,
  permissões e auditoria. As units específicas de cadastro delegam ao
  formulário-base.
- O repositório também contém CSVs de carga inicial e documentação operacional
  sobre regras, importação, backup, relatórios e limitações.

## Achados e mudanças feitas

1. A conta inicial `admin/admin` podia continuar ativa sem troca de senha.
   Agora o login exige uma senha substituta de pelo menos 8 caracteres,
   confirmação idêntica e bloqueia a reutilização literal de `admin`. A
   atualização usa o mesmo campo de hash existente; não houve migração do
   banco.
2. O MD5 com sal fixo continua sendo usado. A solicitação de troca inicial
   reduz a permanência da credencial padrão, mas não fortalece o algoritmo nem
   representa conformidade com requisitos atuais de segurança/LGPD.
3. Telas principais e impressos usavam verde institucional como cor primária.
   O padrão desta revisão usa azul-marinho e tons neutros; os logotipos
   institucionais existentes foram preservados.
4. O cartão “Itens monitorados” mostrava sempre quatro itens por veículo,
   mesmo sem intervalos cadastrados. Agora “Intervalos configurados” conta
   somente campos de intervalo com valor positivo. Odômetros ausentes também
   são exibidos como não informados, em vez de zero, e não geram previsão
   enganosa de troca vencida.
5. Os registros relacionados são protegidos por validações aplicacionais,
   mas o esquema não declara chaves estrangeiras ou índices únicos para
   logins/números de viagem. Operações concorrentes e bancos legados com
   duplicidades exigem análise/migração específica antes de impor restrições.
6. O backup copia o arquivo `.mdb` diretamente enquanto a conexão ADO do
   aplicativo está aberta. Esta revisão não alterou esse mecanismo: cópias
   devem ser verificadas e restaurações testadas em duplicata antes de uso
   operacional.
7. PRIME continua desativado até receber uma exportação real para confirmar
   formato e mapeamento; ativá-lo sem amostra poderia corromper lançamentos.
8. Após diagnóstico de compilação informado pelo setor, `uFrmLogin` e
   `uFrmMenu` passaram a importar explicitamente `DB`, que declara
   `loCaseInsensitive` e `dsEditModes`; os índices do cabeçalho CSV são
   inicializados antes da busca, removendo os avisos de variável possivelmente
   não inicializada.

## Validação desta revisão

- Inspeção estática dos fontes, do projeto, dos CSVs e da documentação
  existente; nenhuma regra de negócio foi testada contra uma instância Access.
- `git diff --check`: sem erros de whitespace.
- Delphi 7, Windows, Wine, ADO e Jet 4.0 não estão disponíveis neste ambiente.
  Free Pascal 3.2.2 e suas unidades FCL/DB foram instalados para uma checagem
  auxiliar: um programa mínimo confirmou os identificadores `DB`; a tentativa
  de compilar o projeto falha já em `Forms`, ausente no alvo Linux. Isso não
  substitui a compilação Delphi 7. Abertura das telas, impressão, persistência
  e migração de banco não foram executadas nem podem ser declaradas aprovadas.
- Não foram alteradas tabelas existentes e nenhum dado foi apagado. Não é
  necessária migração para as alterações de código desta revisão.
- O arquivo PDF de requisitos está presente no repositório, mas não foi
  possível validar seu conteúdo no ambiente sem ferramenta de leitura de PDF;
  os requisitos funcionais foram conferidos pelas fontes e pela documentação
  textual versionada.

## Próximas verificações obrigatórias

1. Compilar no Delphi 7 com os componentes ADO/Indy instalados e validar o
   primeiro acesso, cancelamento e gravação da troca da senha inicial.
2. Em cópia do banco, testar cadastro/edição/exclusão, permissões, vínculos,
   conflitos de viagem, filtros, consumo, relatórios, backup/restauração e
   importações.
3. Verificar os resultados e a política de senha com os responsáveis por
   segurança/LGPD; planejar substituição do hash legado e controles de acesso
   antes de qualquer implantação com dados pessoais.
4. Avaliar backup consistente e coordenação de concorrência na infraestrutura
   real; não tratar Access em pasta compartilhada como sincronização central.
5. Homologar o formulário de autorização e a importação PRIME com documentos
   oficiais e amostras reais.

Esta revisão melhora áreas verificáveis, mas **não certifica o sistema como
integralmente finalizado ou pronto para implantação**.
