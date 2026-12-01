# Segurança

Mantenha fora do Git tokens GitHub, Firebase e Shorebird, tokens de depuração App Check, credenciais Gemini diretas, contas de serviço, senhas e chaves de assinatura. Arquivos reais de configuração são ignorados. Os exemplos usam campos vazios ou valores ilustrativos.

Configurações públicas Firebase, IDs OAuth e chaves reCAPTCHA são distribuídos nos apps compilados. Arquivos locais evitam publicar os valores no repositório. A proteção dos dados depende de Authentication, regras Firestore, restrições de APIs e App Check. Revogue tokens de depuração de aparelhos que deixaram de ser usados.

## Acesso

O repositório público pertence à conta Fernando-Almeida582, com o proprietário como único usuário com escrita. A visibilidade pública permite leitura e forks do código. Revise colaboradores, convites, deploy keys e GitHub Apps. CODEOWNERS identifica o responsável pelo código. A autorização de escrita é aplicada pelo GitHub. Proteções adicionais de branches podem depender do plano contratado.

## Verificar

```sh
git config core.hooksPath .githooks
python3 scripts/check_secrets.py --all
git diff --cached
```

O hook verifica o conteúdo staged, inclusive arquivos adicionados com `git add -f`. Ele cobre arquivos sensíveis e padrões conhecidos de credenciais. Faça revisão humana complementar. Hooks locais podem ser desativados.

Se uma credencial for publicada, revogue-a e limpe o histórico antes de liberar o repositório. Remover a linha em um commit posterior mantém o valor nos commits antigos.

Relate problemas ao proprietário por canal privado. Evite publicar tokens, e-mails, refeições ou dumps em issues.

[Checklist Firebase](https://firebase.google.com/support/guides/security-checklist) · [Permissões GitHub](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/permission-levels-for-a-personal-account-repository)
