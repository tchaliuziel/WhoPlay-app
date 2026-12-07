# WhoPlay

**Encontra. Marca. Joga.**

Projeto Multidisciplinar — Desenvolvimento de uma aplicação móvel em Flutter.

## Grupo 6

| Nome | Número |
| --- | --- |
| Cristiano Cordeiro | 20251285 |
| Hélio José | 20250953 |
| Sebastião Cardoso | 20251225 |
| Tchali Tchalimba | 20252440 |

Repositório: https://github.com/tchaliuziel/WhoPlay-app

## Tema

O WhoPlay é uma aplicação que liga pessoas para praticar desporto (padel, ténis,
futebol, BJJ e outras modalidades). Com base na localização, no nível, na
disponibilidade e no objetivo de cada utilizador, a aplicação mostra os jogadores
mais compatíveis e os jogos com vagas perto de si.

## Ecrãs disponíveis

A app tem os 10 ecrãs dos mockups. Abre no **Login**; depois de entrar, a barra
inferior tem 5 entradas: Jogadores, Mapa, **+** (Criar jogo), Convites e Perfil.

| Nº | Ecrã | Como se chega |
| --- | --- | --- |
| 01 | Login | Ecrã inicial e depois de "Terminar sessão" |
| 02 | Onboarding (desportos) | Login → "Criar conta" → preencher e criar |
| 03 | Perfil | Separador Perfil |
| 04 | Encontrar jogadores | Separador Jogadores |
| 05 | Perfil do jogador | Jogadores → "Ver perfil" |
| 06 | Convites e avisos | Separador Convites (ou depois de enviar um convite) |
| 07 | Criar jogo | Botão verde **+** da barra inferior |
| 08 | Mapa | Separador Mapa |
| 09 | Detalhe do jogo | Mapa → "Ver jogo", ou depois de criar um jogo |
| 10 | Check-in por QR Code | Detalhe do jogo → "Entrar no jogo" / "Ver o meu QR Code" |

O ecrã "Criar conta" (registo) não está nos mockups e segue o estilo do "Criar jogo".

## Instruções de execução

Requisitos: Flutter SDK 3.22 ou mais recente (testado com o Flutter 3.47 / Dart 3.13)
e ligação à internet na primeira execução (as fontes Bricolage Grotesque e DM Sans
são descarregadas pelo pacote `google_fonts`).

Na pasta do projeto:

```bash
flutter pub get
flutter run -d chrome
```

Para correr num emulador Android ou num telemóvel ligado ao PC:

```bash
flutter devices
flutter run -d <id-do-dispositivo>
```

Para verificar o código:

```bash
flutter analyze
flutter test
```

## API do login (`api_login/`)

O login, o registo, os desportos do onboarding e o perfil (nome, email, desportos,
horários) são guardados a sério no MySQL do XAMPP, através da API em `api_login/`
(Node.js + Express, base de dados `whoplay_login`).

1. Ligar o MySQL no XAMPP.
2. Só da primeira vez: importar `api_login/schema.sql` no phpMyAdmin (cria a base de
   dados `whoplay_login` e as tabelas).
3. Só da primeira vez: instalar as dependências da API (`node_modules` não vai para o Git):

```bash
cd api_login
npm install
```

4. Arrancar a API (fica em `http://localhost:3000`):

```bash
cd api_login
npm start
```

Cada pessoa tem a sua própria base de dados no seu XAMPP: as contas criadas num PC não
existem nos outros. Na primeira vez, cria uma conta em "Criar conta".

5. Correr a app: `flutter pub get` e depois `flutter run -d chrome`.

## Base de dados na Azure (`backend/`)

Em vez de cada pessoa ter a base de dados no seu XAMPP, o grupo pode partilhar **uma só**
base de dados na **Azure Database for MySQL – Flexible Server**. O backend continua igual
(MySQL + `mysql2`); só muda o `.env`.

### 1. Criar o servidor (portal da Azure, uma vez por grupo)

1. Em <https://portal.azure.com> → **Criar um recurso** → *Azure Database for MySQL* →
   **Servidor flexível**.
2. Preencher:
   - Grupo de recursos: `whoplay` (novo)
   - Nome do servidor: por exemplo `whoplay-db` (fica `whoplay-db.mysql.database.azure.com`)
   - Região: *West Europe* (ou a mais próxima)
   - Versão do MySQL: **8.0**
   - Tipo de carga: **Para projetos de desenvolvimento** → escalão *Burstable B1ms*
     (incluído na conta gratuita / Azure for Students durante 12 meses)
   - Autenticação: **Apenas MySQL** → utilizador `whoplayadmin` + palavra-passe forte
3. **Rede**: *Acesso público* → **Adicionar endereço IP do cliente atual** (cada pessoa do
   grupo tem de adicionar o seu IP em *Rede* → *Regras de firewall*).
4. **Rever + criar** (demora ~5 minutos).

### 2. Ligar o backend à Azure

No `backend/.env` (copiado do `.env.example`):

```env
DB_HOST=whoplay-db.mysql.database.azure.com
DB_PORT=3306
DB_USER=whoplayadmin
DB_PASSWORD=a-palavra-passe-que-escolheram
DB_NAME=whoplay
DB_SSL=true
```

Testar a ligação:

```bash
cd backend
npm run db:testar
```

### 3. Enviar as tabelas e os dados (só uma pessoa, uma vez)

Base de dados nova, com os dados de exemplo:

```bash
cd backend
npm run db:importar -- ../database/schema.sql ../database/seed.sql
```

Ou, para levar os dados atuais do XAMPP, exportar primeiro a base `whoplay` no phpMyAdmin
(**Exportar** → SQL) e importar esse ficheiro:

```bash
npm run db:importar -- C:/Users/<nome>/Downloads/whoplay.sql
```

Depois é só `npm start`: a API passa a usar a Azure e todos veem os mesmos utilizadores,
jogos e convites.

**Problemas comuns**
- `ETIMEDOUT` / `ECONNREFUSED` → falta o teu IP nas regras de firewall do servidor.
- `connections using insecure transport are prohibited` → falta `DB_SSL=true`.
- `ER_ACCESS_DENIED_ERROR` → utilizador/palavra-passe errados.
- Para voltar ao XAMPP basta repor `DB_HOST=localhost`, `DB_USER=root`, `DB_PASSWORD=`
  e `DB_SSL=false`.
- O `.env` tem a palavra-passe da Azure: **nunca** o enviem para o GitHub (já está no
  `.gitignore`); partilhem-na por mensagem privada.

## API na Azure + app nos telemóveis (apresentação)

Com a base de dados na Azure, falta pôr também a **API** na Azure. Assim qualquer
telemóvel, com Wi-Fi ou dados móveis, usa a mesma base de dados sem o PC estar ligado.

```text
Telemóvel A ─┐
Telemóvel B ─┼─ HTTPS ─▶ Azure App Service (API Node) ─ TLS ─▶ Azure MySQL
Telemóvel C ─┘
```

### 4. Deixar a API chegar à base de dados

No portal, no servidor MySQL → **Rede** → marcar
**"Permitir acesso público de qualquer serviço do Azure…"** → Guardar.

### 5. Criar a Web App (portal, uma vez)

**Criar um recurso** → **Aplicação Web**:
- Grupo de recursos: `whoplay` (o mesmo da base de dados)
- Nome: `whoplay-api` (fica `https://whoplay-api.azurewebsites.net`; se estiver ocupado,
  escolham outro e usem-no nos passos seguintes)
- Publicar: **Código** · Pilha de runtime: **Node 22 LTS** · Sistema operativo: **Linux**
- Região: a **mesma** da base de dados (se a Azure for Students recusar a região,
  experimentem *North Europe* ou *Sweden Central* nos dois recursos)
- Plano: **Gratuito F1** → **Rever + criar**

Depois, na Web App → **Definições** → **Variáveis de ambiente** → adicionar (iguais ao
`.env`, **exceto** `PORT`, que a Azure define sozinha):

| Nome | Valor |
| --- | --- |
| `DB_HOST` | `whoplay-db.mysql.database.azure.com` |
| `DB_PORT` | `3306` |
| `DB_USER` | `whoplayadmin` |
| `DB_PASSWORD` | a palavra-passe |
| `DB_NAME` | `whoplay` |
| `DB_SSL` | `true` |
| `JWT_SECRET` | um texto comprido e aleatório |
| `JWT_EXPIRES_IN` | `7d` |
| `SCM_DO_BUILD_DURING_DEPLOYMENT` | `true` (a Azure corre o `npm install`) |

Em **Configuração** → **Comando de arranque**: `npm start`.

### 6. Enviar o código da API

Instalar a Azure CLI (uma vez) e iniciar sessão:

```powershell
winget install -e --id Microsoft.AzureCLI
az login
```

Na pasta `backend`, criar um zip **sem** `node_modules` e **sem** `.env`, e enviá-lo:

```powershell
cd backend
Compress-Archive -Force -Path src, scripts, package.json, package-lock.json -DestinationPath ..\api.zip
az webapp deploy --resource-group whoplay --name whoplay-api --src-path ..\api.zip --type zip
```

Testar no browser: `https://whoplay-api.azurewebsites.net/saude` deve responder
`{"api":"ok","base_de_dados":"ok"}`. Sempre que mudarem o backend, repitam o passo 6.

### 7. Gerar o APK para os telemóveis

```powershell
flutter build apk --release --dart-define=API_URL=https://whoplay-api.azurewebsites.net
```

O ficheiro fica em `build/app/outputs/flutter-apk/app-release.apk`. Copiem-no para cada
telemóvel (cabo, Google Drive, WhatsApp…) e instalem-no, aceitando "instalar apps de
fontes desconhecidas".

### No dia da apresentação

- **10 minutos antes**, abram `…/saude` no browser. No plano F1 a API "adormece" quando
  não é usada e o primeiro pedido pode demorar ~20 s.
- Criem as contas de demonstração antes e testem com 2 telemóveis.
- **Plano B** (sem internet): API e XAMPP no PC, telemóveis no hotspot do PC e um APK
  feito com `--dart-define=API_URL=http://<IP-do-PC>:3000`. Isto exige
  `android:usesCleartextTraffic="true"` no `AndroidManifest.xml` e a porta 3000 aberta
  na firewall do Windows.
- **Depois da apresentação**, **parem** o servidor MySQL no portal (botão *Parar*) para
  não gastarem crédito.

## Funcionalidades simuladas

Tudo o resto ainda funciona **sem servidor**: em `lib/services/api.dart` os jogadores,
jogos, convites e avisos são guardados em memória. Por isso:

- **Dados de exemplo:** os jogadores, o jogo, os convites e os avisos vêm de
  `lib/data/dados_exemplo.dart` (os mesmos do `database/seed.sql`).
- **Ações que funcionam (em memória):** enviar convites, aceitar/recusar convites,
  criar um jogo, entrar num jogo e ver o QR Code de check-in. Ao fechar ou recarregar
  a app volta tudo ao início.
- **Perfil:** localidade, raio, objetivo e avaliação ainda não estão na base de dados
  e mostram os valores de exemplo.
- **Filtros sem ação:** as pílulas "Padel", "Ténis", "Até 5 km", "Hoje", "Raio 5 km"
  e "Jogos e jogadores" não filtram a lista.
- **Mapa ilustrativo:** o mapa é um desenho fixo (SVG), não usa o GPS.
- **Ainda por fazer:** "Editar" no Perfil, "Esqueci-me da palavra-passe" e
  "Guardar QR Code" só mostram uma mensagem.

O backend completo (`backend/`, base de dados `whoplay`) ainda não está ligado; a versão
da app para ele está em `arquivo/versao-api/lib/services/api.dart`.

## Estrutura do código

```text
lib/
├── main.dart                    arranque da aplicação
├── data/
│   ├── models.dart              classes de dados (Jogador, Jogo, Perfil…)
│   └── dados_exemplo.dart       dados fixos mostrados nos ecrãs
├── screens/
│   ├── home_shell.dart          barra inferior e troca de separadores
│   ├── login_screen.dart        01 Login
│   ├── register_screen.dart     Criar conta
│   ├── onboarding_screen.dart   02 Onboarding
│   ├── profile_screen.dart      03 Perfil
│   ├── find_players_screen.dart 04 Encontrar jogadores
│   ├── player_profile_screen.dart 05 Perfil do jogador
│   ├── invites_screen.dart      06 Convites e avisos
│   ├── create_game_screen.dart  07 Criar jogo
│   ├── map_screen.dart          08 Mapa
│   ├── game_detail_screen.dart  09 Detalhe do jogo
│   └── checkin_screen.dart      10 Check-in por QR Code
├── services/api.dart            login/perfil na api_login; resto em memória
├── theme/                       cores e tipografia
├── utils/formatos.dart          datas, distâncias e preços em pt-PT
└── widgets/                     componentes reutilizáveis (botões, cartões, ícones…)
test/widget_test.dart            testes unitários
```

Os ícones e o mapa são desenhados em SVG dentro do código (`lib/widgets/app_icons.dart`,
`lib/widgets/logo.dart`, `lib/screens/map_screen.dart`), por isso o projeto não tem
pasta de imagens.
