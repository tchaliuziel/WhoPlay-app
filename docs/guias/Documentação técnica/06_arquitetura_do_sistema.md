# WhoPlay — Arquitetura do sistema

## 1. Visão geral
O WhoPlay utiliza arquitetura cliente-servidor. A aplicação móvel Flutter comunica com uma API REST Node.js/Express. A API executa regras de negócio, autentica com JWT e persiste dados em MySQL/MariaDB.

## 2. Diagrama
```mermaid
flowchart TB
 U[Utilizador] --> APP[Aplicação Flutter]
 APP -->|HTTP/JSON + JWT| API[API REST Node.js / Express]
 APP -->|Bytes de imagem| API
 API --> AUTH[Middleware JWT]
 API --> ROUTES[Rotas REST]
 ROUTES --> LOGIC[Utilitários e lógica de negócio]
 LOGIC --> POOL[Pool mysql2/promise]
 POOL --> DB[(MySQL / MariaDB)]
 API -->|JSON ou imagem| APP
```

## 3. Componentes
### Aplicação Flutter
Apresenta os ecrãs de autenticação, onboarding, perfil, descoberta de jogadores, mapa/campos, jogos, convites, avisos e check-in. `lib/services/api.dart` centraliza pedidos HTTP; `lib/data/models.dart` contém modelos de dados utilizados pela interface.

### API REST
`backend/src/server.js` configura Express, CORS, JSON, rotas públicas/privadas e tratamento de erros. As rotas estão organizadas por domínio funcional.

### Autenticação
Registo/login usam bcryptjs e JWT. O middleware de autenticação valida o token e disponibiliza `req.utilizadorId`. Algumas operações verificam ainda o papel de organizador.

### Persistência
`backend/src/db.js` cria um pool `mysql2/promise`, com charset `utf8mb4`, datas em texto, decimais numéricos e limite de ligações configurado. A BD usa InnoDB e integridade referencial.

## 4. Módulos da API
| Módulo | Responsabilidade |
|---|---|
| `/auth` | Registo, login e identidade autenticada. |
| `/modalidades` | Catálogo de modalidades. |
| `/perfil` | Perfil, preferências, disponibilidade e foto. |
| `/fotos` | Consulta de fotografias. |
| `/jogadores` | Pesquisa e compatibilidade. |
| `/campos` | Campos, modalidades e horários. |
| `/jogos` | Criação, inscrição, painel, histórico, estatísticas e check-in. |
| `/convites` | Envio e resposta a convites. |
| `/avisos` | Notificações internas. |

## 5. Fluxo de comunicação
1. Utilizador interage com a interface Flutter.
2. Serviço API constrói pedido HTTP.
3. Em rotas privadas, o cliente envia JWT no cabeçalho Authorization.
4. Express encaminha o pedido para middleware e rota.
5. A rota valida os dados e aplica regras.
6. Consultas parametrizadas acedem à BD.
7. A API devolve JSON ou bytes de imagem e código HTTP.
8. Flutter interpreta a resposta e atualiza o ecrã.

## 6. Tecnologias
| Camada | Tecnologia |
|---|---|
| Cliente | Flutter / Dart |
| Backend | Node.js |
| Framework HTTP | Express |
| Persistência | MySQL 8 / MariaDB 10.4+ |
| Driver | mysql2/promise |
| Autenticação | JSON Web Token |
| Hash de password | bcryptjs |
| Configuração | dotenv |
| Comunicação | REST/HTTP, JSON e bytes |
| Versionamento | Git/GitHub |

## 7. Segurança
- Hash bcrypt para palavras-passe.
- JWT nas rotas privadas.
- SQL parametrizado.
- Validação de parâmetros e campos.
- Transações em operações compostas.
- Upload de imagem com limite de 5 MB e deteção do formato pelos bytes.
- Segredos em variáveis de ambiente.

Para produção: HTTPS, CORS restrito, JWT_SECRET forte, credenciais específicas e backups.

## 8. Ambientes
- Desenvolvimento: API em `http://localhost:3000`.
- Flutter Web/Windows: normalmente usa `localhost`.
- Emulador Android: normalmente acede ao host através de `10.0.2.2`.
- Telemóvel físico: usa o IP local do computador e porta da API.
- Configuração TLS da BD suportada por `DB_SSL=true` e `DB_SSL_CA`.

## 9. Decisões arquiteturais
- Separação Flutter/API permite evoluir cliente e servidor de forma independente.
- REST facilita testes e integração.
- JWT evita manter sessão de servidor por utilizador.
- Base relacional preserva relações e integridade.
- Pool reutiliza ligações à BD.
- Transações evitam estados parciais em operações compostas.

## 10. Trabalho técnico pendente
1. Consolidar tabelas/colunas criadas no arranque do backend dentro dos scripts SQL.
2. Confirmar todas as rotas de gestão de partida e respetivas transições.
3. Testar CORS, HTTPS e gestão de segredos no ambiente de publicação.
4. Definir política de retenção de fotografias e dados de localização.
5. Criar testes de integração automatizados.
