# Meu Diário Alimentar — React

React com Vite, Authentication, Firestore e Firebase AI Logic. Configure o mesmo projeto Firebase do Flutter para compartilhar contas, registros e metas.

## Executar

Use Node.js 22.12+ e npm.

```sh
npm ci
cp .env.example .env.local
```

Preencha `.env.local` com a configuração do app web em Firebase Console → Configurações do projeto → Seus apps. Preencha `VITE_APP_CHECK_SITE_KEY` com a chave pública reCAPTCHA Enterprise cadastrada no App Check.

```sh
npm run dev
```

Para testar Gemini em localhost, adicione `VITE_APP_CHECK_DEBUG=true` em `.env.local` e cadastre o token exibido no console do navegador no Firebase App Check. Mantenha-o privado. O código só habilita esse modo quando Vite está em desenvolvimento.

Autorize localhost e os domínios usados no Authentication. Autorize os domínios de produção no reCAPTCHA Enterprise. Ative Google e e-mail/senha, Firestore e AI Logic com Gemini Developer API.

## Publicar

```sh
npm run build
cp firebase.example.json firebase.json
firebase login
firebase deploy --only hosting --project=SEU_PROJETO_FIREBASE
```

O build lê `.env.local`. Use `.env.production.local` para valores específicos de produção. Esses arquivos são ignorados. Hosting serve `dist` e encaminha rotas para `index.html`. Para múltiplos sites, configure `site` no `firebase.json` local. As regras ficam em `../mobile/firestore.rules`.

## Configuração pública

Variáveis `VITE_*` são incluídas no JavaScript do navegador. Preencha apenas configurações públicas Firebase e chave pública reCAPTCHA. Credenciais Gemini diretas, contas de serviço e tokens privados pertencem ao backend ou às ferramentas. A autorização dos dados usa Firestore Rules e App Check.

[Firebase web](https://firebase.google.com/docs/web/setup) · [App Check web](https://firebase.google.com/docs/app-check/web/recaptcha-enterprise-provider)
