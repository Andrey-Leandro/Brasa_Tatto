# Brasa Tattoo 5.0 — Studio Manager (fundação)

Projeto React + TypeScript + Vite. Identidade visual original, dez imagens reais do artista, site público, orçamento via WhatsApp e editor CMS preparado para Supabase. Sem dados fictícios. Sem senha padrão. Não substitui o site antigo até aprovação.

## 1. GitHub e prévia Cloudflare Pages
1. Extraia o ZIP. Suba **o conteúdo** da pasta para o repositório `brasa-tattoo-studio` (não o ZIP). Inclua os arquivos ocultos `.gitignore`, `.nvmrc` e `.env.example` quando possível. Não envie `.env` real.
2. Cloudflare Dashboard → Workers & Pages → criar aplicação Pages → conectar GitHub → selecionar repositório.
3. Branch `main`, preset Vite (ou React), build `npm run build`, output `dist`, diretório raiz vazio. Node 22 (via `.nvmrc` ou variável NODE_VERSION=22).
4. Publique e compartilhe o endereço `pages.dev`. Sem variáveis Supabase, o site usa o portfólio inicial; `/admin` mostra que a configuração está pendente.

## 2. Banco (próxima etapa)
- Crie projeto Supabase gratuito separado. Execute `supabase/001_cms.sql` UMA vez no SQL Editor. Crie/convidar o usuário do artista no Auth e vincule apenas o UUID autorizado em `studio_admins` conforme comentário do SQL. Desabilite novos cadastros públicos. Configure Site URL e redirect URLs para o domínio correto.
- Em Cloudflare Pages, configure `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY` (chave pública/publishable ou anon legada, nunca secret/service_role) e faça novo deploy.
- Abra `/admin`, faça login com usuário autorizado, revise dados iniciais e publique. O conteúdo passa a ser lido do banco; futuras publicações não exigem deploy. Edição de senha autenticada implementada; convite/recuperação de senha e SMTP externo precisam ser configurados e testados na etapa de Auth.
- Fotos são comprimidas para WebP no navegador e enviadas para bucket público, destinado exclusivamente a trabalhos autorizados para divulgação. Remover uma foto do portfólio remove sua referência do CMS, não o arquivo do Storage; limpeza de órfãos será implementada posteriormente. Links diretos de imagens públicas podem continuar acessíveis.
- Rascunhos do editor ficam na memória da página até publicação. Conflitos de revisão impedem sobrescrita silenciosa. Recarregar sem publicar perde o rascunho.

## Desenvolvimento no Codespaces
`npm install` → `npm run dev -- --host 0.0.0.0` (porta 5173). Para compilar, `npm run build`. Dependências ainda precisam ser instaladas; gere e versione `package-lock.json` após primeira instalação.

## Escopo desta entrega
Site público, galeria com filtros, visualização ampliada, formulário WhatsApp, CMS de seções, títulos, fotos, categorias, promoções e flash com preço, validade, visibilidade e prévia, login e alteração de senha via Supabase, SQL com RLS. O CMS necessita integração real para funcionar. Não inclui ainda agenda, clientes, financeiro, PDF, PWA, recuperação de senha, notificações ou anamnese. A infraestrutura e as políticas devem ser testadas com usuários anon, autenticado sem permissão e administrador antes de usar em produção. Não utilize este banco para dados sensíveis de clientes nesta etapa.

## Validação
O ambiente de geração não conseguiu acessar o registry npm; a instalação e a compilação completas deverão ser feitas no Codespaces/Cloudflare. Não houve execução do SQL em Supabase real. Verifique as rotas, login, upload, concorrência, expiração e responsividade antes da entrega ao artista.
