# Status dos requisitos

Este quadro descreve o que o protótipo entrega hoje e o que depende de
infraestrutura ou informação ainda não fornecida.

## Requisitos funcionais

| Requisito | Situação | Observação |
| --- | --- | --- |
| RF01–RF04 | Implementado | Login, permissões por tabela, usuários e veículos |
| RF05 | Pendente de amostra | Importação PRIME permanece desativada; falta arquivo real de exemplo |
| RF06–RF14 | Implementado | Cadastros, viagens, consultas por curso e autorizações DAP/STO |
| RF15 | Parcial | Painel atualiza localmente a cada 30 segundos, sem servidor central |
| RF16–RF17 | Parcial | Autorização com cabeçalho institucional e despesas por veículo; corpo da autorização aguarda homologação |
| RF19–RF20 | Implementado | Manutenções preventivas/corretivas e alertas de óleo, pneus, freios e filtros |
| RF21–RF26.1 | Implementado | Filtros por período, relatórios mensais/anuais, totais, barras e impressão |
| RF27–RF27.1 | Parcial | O painel lista veículos e status; não há filtro exclusivo para ônibus |
| RF28–RF29 | Parcial | Auditoria e impressos disponíveis; o modelo de autorização ainda precisa de aprovação institucional |

## Requisitos não funcionais

| Requisito | Situação | Observação |
| --- | --- | --- |
| RNF01 | Parcial | O primeiro acesso exige trocar a senha inicial por uma senha com pelo menos 8 caracteres; senhas continuam armazenadas como hash MD5 com sal fixo, inadequado para produção |
| RNF02 | Não implementado | O protótipo não oferece controles suficientes para declarar conformidade com a LGPD |
| RNF03 | Parcial | Há backup diário ao iniciar o sistema e opção manual; não existe agendamento independente do aplicativo |
| RNF04 | Parcial | Atualização local temporizada; sincronização instantânea em servidor não existe nesta arquitetura Access |
| RNF05 | Parcial | Despesas têm campo para o número interno PRIME; importação automática aguarda amostra do PRIME |
| RNF06 | Implementado | Login e senha no início da sessão |
| RNF07 | Parcial | Administração de usuários/permissões é restrita ao administrador; não há cadastro/bloqueio de dispositivos |
| RNF08–RNF09 | Implementado | Avisos não bloqueantes para hodômetro e conflitos de viagem |

## Pendências para operação institucional

1. Fornecer um arquivo de exportação PRIME e o mapeamento esperado para ativar
   a importação sem adivinhar o formato.
2. Se for necessária disponibilidade sincronizada entre postos, definir e
   implantar uma arquitetura com serviço de dados compartilhado; Access em
   pasta de rede não garante atualização realmente instantânea.
3. Antes de uso com dados pessoais em produção, substituir o hash legado e
   realizar avaliação formal de segurança e LGPD. A exigência de troca da
   senha inicial reduz o risco de credenciais padrão persistentes, mas não
   corrige a fragilidade criptográfica do MD5 com sal fixo.
4. Confirmar no Windows, com Delphi 7, ADO e Jet 4.0, a compilação, a migração
   de um banco existente e a impressão nos navegadores utilizados pelo setor.
