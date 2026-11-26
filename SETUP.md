# Preparação do ambiente

## 1. Flutter e Android Studio

Depois de instalar o Android Studio e o Flutter SDK, abra um terminal em `app_flutter` e execute:

```powershell
flutter create --platforms=android .
flutter pub get
flutter run --dart-define=DEMO_MODE=true
```

O primeiro comando gera somente os arquivos nativos do Android que dependem do Flutter SDK instalado.

Para consumir a API real no emulador Android:

```powershell
flutter run --dart-define=DEMO_MODE=false --dart-define=API_URL=http://10.0.2.2:8080/api
```

Em um celular físico, substitua `10.0.2.2` pelo IP do computador na rede local.

## 2. Login Google

1. Crie um projeto no Google Cloud/Firebase.
2. Cadastre o aplicativo Android e a impressão SHA-1.
3. Baixe `google-services.json` para `app_flutter/android/app/`.
4. Configure `GOOGLE_CLIENT_ID` no backend.

O botão funciona somente depois dessas credenciais. O login por e-mail funciona sem essa configuração.

## 3. PostgreSQL

Com Docker instalado, execute na raiz:

```powershell
docker compose up -d postgres
```

Banco criado:

- Host: `localhost`
- Porta: `5432`
- Database: `hortifruti`
- Usuário: `horti`
- Senha: `horti_dev`

## 4. Backend Java

Requisitos: Java 17 e Maven 3.9+.

```powershell
cd backend_java
mvn spring-boot:run
```

A API ficará disponível em `http://localhost:8080/api`.

Credenciais iniciais configuráveis:

- `ADMIN_EMAIL` (padrão: `admin@horti.com`)
- `ADMIN_PASSWORD` (padrão apenas acadêmico: `admin123`)
- `JWT_SECRET` (trocar em produção)
- `GOOGLE_CLIENT_ID`

## 5. Ordem recomendada

1. Executar o app em modo demonstração.
2. Subir PostgreSQL e backend.
3. Testar login por e-mail com a API real.
4. Configurar o projeto Google e testar o login Google.
