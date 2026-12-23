# Relatórios e impressos

Relatórios, tabelas e autorização de saída são gerados em HTML e abertos no
navegador. Use a função **Imprimir** do navegador para imprimir em papel ou
escolha **Salvar como PDF**; o aplicativo não gera PDF diretamente.

O cabeçalho reproduz a identificação institucional de referência — Serviço
Público Federal, Ministério da Educação, Secretaria de Educação Profissional e
Tecnológica, IF Baiano, Campus Santa Inês e Setor de Transportes — e usa o
brasão de `imagens/brasao-republica.jpg`. Os logotipos do IF Baiano e o ícone
de caminhão aparecem no rodapé. O ícone de caminhão veio da planilha e não foi
confirmado como marca oficial do Setor de Transportes.

Os HTMLs são gravados em `dados/`; por isso, as imagens são referenciadas
relativamente como `../imagens/...`. Mantenha essa estrutura ao mover arquivos
para impressão.

O relatório permite selecionar período e apresenta totais por veículo, receita,
despesas, manutenção, saldo, custo por km e resultados anuais e mensais. A
coluna de gastos comparativos exibe barras proporcionais ao maior custo do
período selecionado. Os formulários usam tabela financeira com totais
destacados e cabeçalho repetido ao imprimir. A autorização contém os campos e
linhas de assinatura do sistema, mas seu corpo
precisa ser conferido pelo setor responsável contra o formulário institucional
aprovado antes do uso oficial.
