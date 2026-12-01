# Meu Diário Alimentar

Aplicativos Flutter e React para registrar refeições, estimar calorias, proteínas, carboidratos e gorduras com Gemini e acompanhar metas opcionais por dia, semana, mês ou intervalo personalizado.

| Pasta | Cliente | Instruções |
| --- | --- | --- |
| mobile | Flutter Android/iOS com arquitetura MVC | [Executar Flutter](mobile/README.md) |
| web | React e Vite, responsivo | [Executar React](web/README.md) |

Os dois clientes compartilham Firebase Authentication e Cloud Firestore quando configurados no mesmo projeto. O cálculo nutricional usa Firebase AI Logic. O usuário revisa e confirma as estimativas antes de salvar. A semana vai de segunda a domingo. O período personalizado inclui ambas as datas.

## Preparar

Instale Git e Python 3, além dos requisitos do cliente escolhido.

```sh
git clone https://github.com/Fernando-Almeida582/meu-diario-alimentar.git
cd meu-diario-alimentar
git config core.hooksPath .githooks
python3 scripts/check_secrets.py --all
```

Configure Firebase com Google e e-mail/senha no Authentication, Cloud Firestore e AI Logic com Gemini Developer API. Configure o App Check por plataforma. Arquivos reais de configuração são locais e ignorados pelo Git. Os exemplos e os READMEs de cada cliente explicam como recriá-los.

## Dados

Refeições ficam em `users/{uid}/entries`, metas em `users/{uid}/nutritionGoals` e metas de proteína antigas em `users/{uid}/goals`. As regras de `mobile/firestore.rules` restringem os documentos à conta autenticada e validam os campos.

## Enviar alterações

O repositório é público e o proprietário Fernando-Almeida582 é o único usuário com escrita. Qualquer pessoa pode consultar ou criar um fork do código. Revise colaboradores, convites, deploy keys e GitHub Apps antes de conceder acesso. CODEOWNERS identifica o responsável. O bloqueio de escrita é aplicado pelas permissões do GitHub.

```sh
python3 scripts/check_secrets.py --all
git add .
git diff --cached --stat
git commit -m "Descreva a alteração"
git push origin main
```

O hook inspeciona o conteúdo staged antes de criar o commit. Habilite-o em cada clone com `git config core.hooksPath .githooks`. Consulte [SECURITY.md](SECURITY.md).

## Verificar

```sh
cd mobile
flutter analyze
flutter test
cd ../web
npm ci
npm run build
```

## Chat e custos da IA

O chat tem integração real com Gemini via Firebase AI Logic. Seu funcionamento depende da configuração do Firebase e App Check e da disponibilidade do modelo e da cota. Rodar em desenvolvimento também pode consumir cota da API.

O clone público contém exemplos de configuração. Para executar o chat, configure seu próprio Firebase ou obtenha autorização do proprietário para usar o projeto existente. Publicar ou clonar o código por si só não executa chamadas à IA.

A Gemini Developer API oferece acesso gratuito limitado em projetos Spark sem conta de faturamento vinculada, conforme modelo e recurso. Com faturamento vinculado, chamadas podem ser cobradas. Verifique plano e cotas antes de habilitar a IA.

[Preços do Firebase AI Logic](https://firebase.google.com/docs/ai-logic/pricing)
