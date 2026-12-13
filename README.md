# Brasa Tattoo 5.3 — atualização do estúdio

**Não publique automaticamente antes de configurar as variáveis do Worker.** Esta versão parte da 5.2 e não altera contas, galeria, preços ou dados existentes. A rota pública passa a depender de Turnstile e de uma chave privada no Worker. O endereço atual é mantido.

## Implantação no projeto existente 5.2 (ordem obrigatória)

1. Cloudflare > Turnstile: crie um widget em modo Managed. Autorize o hostname atual do Worker (`brasa-tatto.andrey-vicent2409.workers.dev`, sem `https://`). Guarde a sitekey e a secret key. Ao mudar o domínio, adicione também o novo hostname ao widget.
2. Cloudflare > Workers & Pages > Worker existente > Settings > Variables and Secrets: configure as **variáveis de execução**, não apenas as de build, conforme tabela. Use Secret para as duas chaves privadas. Nunca cole a chave privada no GitHub, no frontend, em `.env` VITE_ ou em mensagens. Não altere as variáveis VITE_SUPABASE existentes do build.

| Nome | Tipo | Valor |
| --- | --- | --- |
| TURNSTILE_SITE_KEY | Texto | Sitekey pública do widget |
| TURNSTILE_SECRET_KEY | Secret | Secret key do widget |
| SUPABASE_URL | Texto | URL do projeto existente (https://...supabase.co) |
| SUPABASE_SERVER_KEY | Secret | Chave Secret `sb_secret_...` do projeto Supabase (ou chave legada service_role, se necessário) |

3. Extraia este ZIP. Copie **seu conteúdo**, não o ZIP, para o repositório existente. Não substitua `.git` nem `.env`. Confira que não há `public/_redirects`. Mantenha o Worker `brasa-tatto`, build `npm run build`, deploy `npx wrangler deploy` e raiz `/`. Faça commit e push após configurar os segredos. `wrangler.jsonc` adiciona a rota `/api/*`, preserva variáveis de runtime do painel com `keep_vars` e ativa rate limit de 8 tentativas por minuto por IP (limite aproximado por localização Cloudflare; namespace 5301, altere se já usado por outro binding da conta).
4. Após build e deploy bem-sucedidos, abra `/api/request-config` no endereço atual. Deve retornar somente `siteKey`. Abra o site em janela anônima e envie um orçamento fictício com telefone autorizado. Valide o Turnstile, confira o protocolo, não envie o WhatsApp, verifique se o pedido aparece em **Solicitações** no admin. Neste momento, o caminho antigo direto ao Supabase ainda existe.
5. **Somente após o teste acima passar**, execute `supabase/004_security.sql` no SQL Editor do projeto existente. Isso retira o acesso direto à função de envio de visitantes/autenticados e mantém apenas a role de serviço. Não execute novamente 001, 002 ou 003. Em caso de rollback para a 5.2, restaure a permissão anterior somente se aceitar que o formulário ficará novamente sem antispam. O site antigo em cache deve ser recarregado.
6. Repita o teste do formulário após a migração. Confirme também que chamadas diretas à RPC com a chave pública falham, token ausente/inválido não gera pedido e usuário não autorizado não vê dados. Confira login, saída, recuperação de senha e conteúdo publicado. Teste orçamento, impressão/PDF, recusa e confirmação de sessão com data futura. Verifique duas sessões sobrepostas (a segunda deve falhar). Remova registros fictícios com cuidado antes de entregar.
7. Por último, trate o endereço sem o identificador da conta. O novo domínio deve atender tanto a SPA quanto o backend `/api/*`; não basta publicar a pasta dist no Pages. Se usar Pages, será necessário adaptar a função do Worker, secrets e rate limit. Atualize o hostname permitido do Turnstile, a Site URL e redirect URLs de recuperação do Supabase. Não desative o endereço atual antes de testar o novo.

## Verificação realizada e limites

- `npm test`: testes simulados da API e do fuso. Não efetuam chamadas ao banco ou à conta real.
- Sintaxe TS/TSX verificada por transpileModule; build integral não executado porque o registro npm estava inacessível. A publicação e os testes de navegador e banco continuam obrigatórios.
- Painel abre em Solicitações, com contador de pendências, atualização a cada 20 segundos enquanto visível e filtros de estado. Não envia notificações push fora do painel. A lógica de exclusão de intervalos da migração 002 continua ativa.
- Turnstile exige validação no servidor, hostname e action. Rate limit é complementar, não bloqueia todo abuso. As chaves de servidor têm privilégios elevados: mantenha-as restritas ao Worker.
- Impressão/PDF existente foi preservada sem redesign. Não foram configurados chaves reais, SQL, deploy ou novo domínio neste pacote.

Referências: https://developers.cloudflare.com/turnstile/get-started/server-side-validation/ ; https://developers.cloudflare.com/workers/static-assets/binding/ ; https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/ ; https://supabase.com/docs/guides/database/functions

## Supabase (configuração inicial para projetos novos)
- Crie um projeto Free separado. Execute, nesta ordem, `supabase/001_cms.sql`, `supabase/002_studio.sql` e `supabase/003_requests.sql` **uma vez** no SQL Editor de um banco novo. Não execute 001 novamente se já instalado: contém policies com nomes fixos.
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
