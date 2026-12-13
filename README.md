# Brasa Tattoo 5.2 — Studio Manager

Atualização do Brasa Tattoo 5.0: interface editorial com hero fotográfico, galeria de trabalhos reais, menus e acesso explícito ao painel `/admin`. React, TypeScript, Vite e Supabase. Não foram inventadas promoções, valores, clientes ou trabalhos.

## Atualização do projeto existente 5.1 para 5.2
1. No Supabase Brasa_Tatto, execute somente `supabase/003_requests.sql` no SQL Editor. Não execute novamente 001 ou 002. O script cria uma tabela e funções, sem apagar registros existentes.
2. Extraia a versão 5.2, copie para o repositório existente, faça commit e push. Mantenha as variáveis de build, contas e URL Workers já configuradas.
3. Quando o Cloudflare indicar build bem-sucedido, teste em janela anônima: envie um pedido fictício com telefone de teste autorizado, data futura e consentimento. Confira o protocolo e **não abra o WhatsApp**. No admin, em Gestão do estúdio > Solicitações, atualize a lista e procure o mesmo protocolo.
4. Salve o orçamento, verifique a aba Orçamentos (impressão/PDF), confirme uma data e horário futuros com duração, e verifique a Agenda. Teste duas sessões com conflito: a segunda deve falhar sem conversão parcial. Teste a recusa em outro pedido. Confira que um usuário não autorizado não lê solicitações. Remova dados de teste antes da entrega usando o SQL Editor, com cuidado com referências.
5. Só depois de validar, oferecer um novo endereço Pages/domínio e atualizar URLs do Auth, se necessário.

A confirmação não envia WhatsApp automaticamente: o artista pode enviar a mensagem pelo botão do painel. Nenhuma reserva é automática. A migração não implementa CAPTCHA, limitação anti-spam, anexos privados, notificações ou política completa de retenção/exclusão: revisar antes do uso público em escala. O formulário pede consentimento específico para o orçamento. Não use para dados de saúde. Nenhuma mudança foi aplicada ao Supabase real nem publicada nesta entrega.

## Atualizar o GitHub Desktop / Cloudflare Workers
1. Extraia o ZIP e copie seu conteúdo para a pasta local do repositório `Brasa_Tatto` existente, substituindo os arquivos de mesmo nome. Não substitua `.git` ou `.env` local. Não envie o ZIP ao GitHub.
2. Confirme que **não existe** `public/_redirects` (nem outro `_redirects` na saída de build). A configuração `wrangler.jsonc` já fornece fallback de SPA.
3. Commit e Push origin. Mantenha o Worker existente `brasa-tatto`, build `npm run build`, deploy `npx wrangler deploy`, raiz `/`.
4. Após o deploy, teste a home, a galeria, o formulário WhatsApp e `/admin`. O painel fica bloqueado até configurar o Supabase. Não há senha padrão nem cadastro público de administradores.

## Supabase (configuração inicial para projetos novos)
- Crie um projeto Free separado. Execute, nesta ordem, `supabase/001_cms.sql` e `supabase/002_studio.sql` **uma vez** no SQL Editor de um banco novo. Não execute 001 novamente se já instalado: contém policies com nomes fixos.
- No Auth, desabilite cadastro público e configure o domínio do Worker como Site URL. Adicione `https://brasa-tatto.andrey-vicent2409.workers.dev/admin?recover=1` à lista de redirects permitidos. Configure SMTP e teste recuperação. Convide Werlley com o e-mail dele, autorizando seu UUID em `public.studio_admins` conforme comentário do SQL. Não exponha chave secret/service_role, senha do banco nem credenciais SMTP no frontend.
- Cloudflare Worker > Settings > Builds: adicione as variáveis de build `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY` (somente chave pública/anon), depois faça novo deploy. O Vite incorpora essas variáveis durante a compilação.
- Entre em `/admin` com o usuário autorizado. Publique o conteúdo inicial; futuras alterações no CMS não requerem redeploy.
- Fotos públicas são comprimidas para WebP e enviadas ao bucket público. Use apenas imagens autorizadas para divulgação. Ocultar/remover do portfólio não apaga o arquivo do Storage, nem revoga links públicos existentes. Limpeza definitiva de arquivos órfãos fica para uma etapa posterior.
- Rascunhos ficam em memória até publicar; prévia não altera o site. Publicação usa controle de revisão. Recarregar antes de publicar perde alterações. Não inclua dados privados no CMS.

## Recursos nesta entrega
- Site público e novo layout, portfólio com filtros e ampliação, inspiração para orçamento, revisão e envio pelo WhatsApp.
- CMS: título, bio, imagens principais, categorias, ordem e visibilidade de seções/fotos, promoções com valores e período, Flash Tattoos com disponibilidade/exclusividade, guia de valores, upload e prévia.
- Conta: login, alteração de senha, solicitação e fluxo de recuperação (dependem de Auth/SMTP e teste do link).
- Gestão: cadastro/edição de clientes, sessões e bloqueios de agenda com restrição de conflito no banco, cancelamento/conclusão, orçamentos com sinal solicitado e impressão/salvar como PDF pelo navegador, registros de receitas/despesas e resumo por mês. A agenda é gerenciada pelo artista; solicitações públicas são registradas antes do WhatsApp; somente o administrador confirma uma sessão. Sinal solicitado é distinto de receita recebida.
- SQL inclui políticas RLS para impedir acesso de visitantes e usuários não autorizados aos dados comerciais privados. Testar as permissões antes de inserir dados reais.

## Limites e próximos passos
Ainda faltam consulta pública de disponibilidade em tempo real e acompanhamento seguro da reserva, fluxo de múltiplas sessões por projeto, notificações, anamnese/consentimento, PWA completo, anexos privados, configuração de contatos e MFA. A interface não contém dados fictícios. Listagens de gestão carregam até 1000 registros; paginação será necessária para volume maior. O PDF usa impressão do navegador, não download direto. Nenhuma migração foi executada em banco real. Não inserir informações de saúde nessa versão.

## Teste
`npm install` e `npm run build`; `npm run dev -- --host 0.0.0.0` para testar no Codespaces. Gere e versione `package-lock.json`. A verificação de sintaxe TypeScript passou; o registry npm não estava acessível no ambiente de geração, impedindo a compilação completa e teste visual nesta entrega. A compilação completa da 5.2 também não pôde ser feita: registry npm indisponível (EAI_AGAIN). A verificação de sintaxe via transpileModule passou. A primeira compilação real será feita pelo Cloudflare. Testar responsividade, login, RLS, upload, restauração de senha, publicação, conflitos de agenda e financeiro antes de entregar ao artista.
