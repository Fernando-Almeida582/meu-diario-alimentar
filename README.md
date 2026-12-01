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

O repositório deve permanecer privado e ter o proprietário Fernando-Almeida582 como único usuário com escrita. Revise colaboradores, convites, deploy keys e GitHub Apps antes de conceder acesso. CODEOWNERS identifica o responsável. O bloqueio de escrita é aplicado pelas permissões do GitHub.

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
