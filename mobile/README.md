# Meu Diário Alimentar — Flutter

Cliente Android/iOS em MVC, com Firebase Authentication, Firestore e Gemini via Firebase AI Logic.

## Configurar e executar

Instale Flutter com Dart 3.12+, Firebase CLI, Android SDK e JDK compatíveis com seu Flutter. iOS exige macOS e Xcode.

```sh
flutter pub get
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=SEU_PROJETO_FIREBASE --platforms=android,ios,web
cp firebase.example.json firebase.json
cp shorebird.example.yaml shorebird.yaml
flutter devices
flutter run -d ID_DO_APARELHO
```

FlutterFire gera `lib/firebase_options.dart`, `android/app/google-services.json` e `ios/Runner/GoogleService-Info.plist`, ignorados pelo Git. `lib/firebase_options.example.dart` documenta o formato. Para conectar ao serviço existente, obtenha os arquivos locais do proprietário. Para outro projeto, registre os apps com os identificadores dos targets.

O `shorebird.yaml` é um asset obrigatório. Restaure o arquivo do app existente ou preencha seu app ID. Para um novo app, execute `shorebird init` após autenticar.

No Firebase, ative Authentication com Google e e-mail/senha, Firestore e AI Logic com Gemini Developer API. Verifique a disponibilidade do modelo configurado em `lib/services`.

## Android

Cadastre os SHA-1 e SHA-256 da chave de assinatura no Firebase. Debug usa o token de depuração do App Check, registrado no console Firebase. Release usa Play Integrity, configurado para o método de distribuição.

O build Release existente usa a chave debug local para uso pessoal. Atualizações exigem a mesma chave e versionCode crescente. Para publicação em loja, configure uma chave de produção por arquivos locais ignorados e cadastre seus fingerprints no Firebase.

## iOS

```sh
cp ios/Flutter/GoogleService.example.xcconfig ios/Flutter/GoogleService.local.xcconfig
open ios/Runner.xcworkspace
```

Preencha `GOOGLE_CLIENT_ID` com `CLIENT_ID` do plist Firebase e `GOOGLE_REVERSED_CLIENT_ID` com `REVERSED_CLIENT_ID`. O arquivo local configura o retorno do login Google em Debug e Release. Selecione sua equipe em Runner → Signing & Capabilities.

Conecte o iPhone e execute o esquema Runner em Debug. A Personal Team gratuita exige renovação do perfil após 7 dias. Cadastre o token de depuração do aparelho no Firebase e mantenha-o privado. `-FIRDebugEnabled` habilita o diagnóstico no console do Xcode.

Release e Profile usam App Attest com fallback para DeviceCheck e exigem equipe compatível com essas capacidades e provedores cadastrados no Firebase.

## Web Flutter

O React fica em `../web`. Para executar o cliente Flutter no navegador, configure o App Check web.

```sh
flutter run -d chrome --dart-define=APP_CHECK_WEB_SITE_KEY=SUA_CHAVE_PUBLICA
```

## Firestore e Shorebird

```sh
firebase deploy --only firestore:rules --project=SEU_PROJETO_FIREBASE
shorebird login
shorebird release android --artifact apk
shorebird patch android --release-version=VERSAO+BUILD
shorebird release ios
shorebird patch ios --release-version=VERSAO+BUILD
```

Restaure o `shorebird.yaml` original para atualizar o app correto. Aumente a versão em `pubspec.yaml` para nova release. Mudanças nativas, de nome ou assets podem exigir nova instalação. IPA instalável exige certificado e perfil válidos.

## Verificar

```sh
flutter analyze
flutter test
```

Modelos em `lib/models`, telas em `lib/views` e operações Firebase em `lib/controllers`.

[Firebase](https://firebase.google.com/docs/flutter/setup) · [App Check](https://firebase.google.com/docs/app-check/flutter/default-providers) · [Shorebird](https://docs.shorebird.dev/code-push/release/)
