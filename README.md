# Brasa Tattoo 5.1 — Studio Manager

Atualização do Brasa Tattoo 5.0: interface editorial com hero fotográfico, galeria de trabalhos reais, menus e acesso explícito ao painel `/admin`. React, TypeScript, Vite e Supabase. Não foram inventadas promoções, valores, clientes ou trabalhos.

## Atualizar o GitHub Desktop / Cloudflare Workers
1. Extraia o ZIP e copie seu conteúdo para a pasta local do repositório `Brasa_Tatto` existente, substituindo os arquivos de mesmo nome. Não substitua `.git` ou `.env` local. Não envie o ZIP ao GitHub.
2. Confirme que **não existe** `public/_redirects` (nem outro `_redirects` na saída de build). A configuração `wrangler.jsonc` já fornece fallback de SPA.
3. Commit e Push origin. Mantenha o Worker existente `brasa-tatto`, build `npm run build`, deploy `npx wrangler deploy`, raiz `/`.
4. Após o deploy, teste a home, a galeria, o formulário WhatsApp e `/admin`. O painel fica bloqueado até configurar o Supabase. Não há senha padrão nem cadastro público de administradores.

## Supabase (ainda não conectado)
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
- Gestão: cadastro/edição de clientes, sessões e bloqueios de agenda com restrição de conflito no banco, cancelamento/conclusão, orçamentos com sinal solicitado e impressão/salvar como PDF pelo navegador, registros de receitas/despesas e resumo por mês. A agenda é gerenciada pelo artista; solicitações públicas seguem via WhatsApp, não são reservas automáticas. Sinal solicitado é distinto de receita recebida.
- SQL inclui políticas RLS para impedir acesso de visitantes e usuários não autorizados aos dados comerciais privados. Testar as permissões antes de inserir dados reais.

## Limites e próximos passos
Ainda faltam agendamento público com horários disponíveis e acompanhamento seguro da reserva, fluxo de múltiplas sessões por projeto, notificações, anamnese/consentimento, PWA completo, anexos privados, configuração de contatos e MFA. A interface não contém dados fictícios. Listagens de gestão carregam até 1000 registros; paginação será necessária para volume maior. O PDF usa impressão do navegador, não download direto. Nenhuma migração foi executada em banco real. Não inserir informações de saúde nessa versão.

## Teste
`npm install` e `npm run build`; `npm run dev -- --host 0.0.0.0` para testar no Codespaces. Gere e versione `package-lock.json`. A verificação de sintaxe TypeScript passou; o registry npm não estava acessível no ambiente de geração, impedindo a compilação completa e teste visual nesta entrega. A primeira compilação real será feita pelo Cloudflare. Testar responsividade, login, RLS, upload, restauração de senha, publicação, conflitos de agenda e financeiro antes de entregar ao artista.
