# Sistema de Controle de Frotas

Protótipo operacional em Delphi 7 para o Setor de Transportes do IF Baiano,
Campus Santa Inês. Usa banco Access local ou em pasta compartilhada, sem
servidor web.

**Não implante este protótipo em produção nem use dados pessoais reais.** O
acesso inicial é `admin` / `admin`, as senhas usam MD5 com sal fixo e o banco
Access compartilhado não oferece garantias de concorrência ou disponibilidade
central. Consulte [Status dos requisitos](Delphi7/docs/STATUS_DOS_REQUISITOS.md)
e conclua as homologações de segurança, LGPD, backup/restauração e operação
antes de qualquer uso institucional.

## Começar

1. No Windows, extraia o pacote e abra `Delphi7/Frotas.dpr` no Delphi 7.
2. Compile e execute. O programa cria o banco `dados\frotas.mdb` na primeira
   execução.
3. Acesse com `admin` / `admin` e altere a senha na tela **Usuários**.

Requer Delphi 7, ADO e o provedor Microsoft Jet OLEDB 4.0. Sem
`frotas.ini`, o banco é local. Para configurar um banco compartilhado, copie
`Delphi7/frotas.ini.exemplo` para `frotas.ini` e ajuste o caminho.

## Documentação

- [Documentação do usuário](Delphi7/docs/GUIA_DO_USUARIO.md): índice para
  operação, importação/backup, relatórios e testes.
- [Documentação do desenvolvedor](Delphi7/docs/GUIA_DO_DESENVOLVEDOR.md):
  índice para ambiente, estrutura, dados, regras e empacotamento.
- [Status dos requisitos](Delphi7/docs/STATUS_DOS_REQUISITOS.md): recursos
  concluídos, parciais e pendentes de dados/infraestrutura.

## Formulários

Cada tela de cadastro tem sua própria unit e classe de formulário em
`Delphi7/src/Forms/`. Os cadastros compartilham regras e controles-base em
`uFrmCadastroBase.pas`. O layout atual é criado por código: não existem
arquivos `.dfm` e as telas não são editáveis visualmente pelo Form Designer.
As units individuais podem ser editadas no Code Editor do Delphi 7; veja o
[guia do desenvolvedor](Delphi7/docs/DESENVOLVIMENTO_DELPHI7.md).

## Empacotar

Execute `./empacotar_delphi7.sh`. O arquivo `dist/Frotas_Delphi7.zip` contém o
projeto Delphi e os dados CSV iniciais, mas não inclui banco, backups ou
executáveis compilados.
