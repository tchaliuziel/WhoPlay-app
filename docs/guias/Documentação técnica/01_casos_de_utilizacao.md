# WhoPlay — Casos de utilização atualizados

**Base:** código consultado no ramo `main` do repositório em dezembro de 2026.

## Atores
- **Visitante:** ainda não autenticado; pode registar-se, iniciar sessão e consultar modalidades.
- **Utilizador autenticado:** gere o perfil, procura jogadores, consulta campos, cria/integra jogos, envia convites e consulta avisos.
- **Organizador:** utilizador que criou um jogo; pode consultar presenças, confirmar check-ins e controlar a partida.

## Catálogo de casos de utilização

| ID | Caso | Ator |
|---|---|---|
| UC01 | Criar conta | Visitante |
| UC02 | Iniciar sessão | Visitante |
| UC03 | Consultar modalidades | Visitante/Utilizador |
| UC04 | Consultar perfil | Utilizador |
| UC05 | Atualizar perfil | Utilizador |
| UC06 | Definir modalidades e níveis | Utilizador |
| UC07 | Definir disponibilidade semanal | Utilizador |
| UC08 | Carregar/remover fotografia | Utilizador |
| UC09 | Procurar jogadores compatíveis | Utilizador |
| UC10 | Consultar jogador | Utilizador |
| UC11 | Consultar campos desportivos | Utilizador |
| UC12 | Consultar detalhe de campo | Utilizador |
| UC13 | Criar jogo | Utilizador |
| UC14 | Listar jogos disponíveis | Utilizador |
| UC15 | Consultar detalhe de jogo | Utilizador |
| UC16 | Inscrever-se num jogo | Utilizador |
| UC17 | Consultar código de check-in | Participante |
| UC18 | Confirmar presença por QR/código | Organizador |
| UC19 | Consultar presenças | Organizador |
| UC20 | Consultar painel, histórico e estatísticas | Utilizador |
| UC21 | Enviar convite | Utilizador |
| UC22 | Aceitar/recusar convite | Destinatário |
| UC23 | Consultar/marcar avisos | Utilizador |
| UC24 | Controlar partida | Organizador |

## Fluxos principais

### UC01 — Criar conta
1. O visitante abre o registo.
2. Introduz nome, email e palavra-passe.
3. A aplicação envia `POST /auth/registo`.
4. A API valida os campos, verifica a unicidade do email e exige palavra-passe com pelo menos 8 caracteres.
5. A API guarda o hash bcrypt e devolve JWT e dados básicos do utilizador.
6. A aplicação inicia a sessão e carrega o perfil.
**Exceções:** dados inválidos (400), email existente (409).

### UC02 — Iniciar sessão
1. O visitante introduz email e palavra-passe.
2. A aplicação envia `POST /auth/login`.
3. A API compara a palavra-passe com o hash guardado.
4. Devolve token JWT e dados do utilizador.
5. A aplicação carrega o perfil.
**Exceção:** credenciais incorretas (401).

### UC03/04 — Consultar modalidades e perfil
- Modalidades: `GET /modalidades`, público, devolve identificador, nome e descrição.
- Perfil: `GET /perfil`, autenticado, devolve dados do utilizador, modalidades, níveis, disponibilidade e versão da fotografia.

### UC05/06/07 — Configurar perfil
- Dados pessoais e localização: `PUT /perfil`, com atualização parcial de nome, localidade, latitude, longitude, raio e objetivo.
- Modalidades: `PUT /perfil/modalidades`, substitui a lista completa numa transação.
- Disponibilidade: `PUT /perfil/disponibilidade`, substitui intervalos semanais numa transação.
- Dias: 1=segunda-feira até 7=domingo; hora final posterior à inicial.
**Exceções:** valores fora dos domínios permitidos (400).

### UC08 — Gerir fotografia
O utilizador envia bytes JPG, PNG ou WebP por `PUT /perfil/foto` (máximo 5 MB); pode remover com `DELETE /perfil/foto`. A consulta pública é feita por `GET /fotos/{id}`.

### UC09/10 — Descobrir jogadores
1. O utilizador seleciona modalidade e raio.
2. A aplicação chama `GET /jogadores?modalidade={id}&raio={km}`.
3. A API cruza modalidade, nível, disponibilidade e localização, calcula distância/compatibilidade e ordena por pontuação.
4. A aplicação apresenta os resultados.
5. Para detalhe, chama `GET /jogadores/{id}?modalidade={id}`.
**Pré-condição:** localização do utilizador autenticado definida. O jogador específico tem de praticar a modalidade.

### UC11/12 — Consultar campos
- `GET /campos` aceita `modalidade`, `aberto=1` e `data=AAAA-MM-DDTHH:mm`.
- Devolve campos, modalidades, distância, horários e estado de abertura.
- `GET /campos/{id}` devolve detalhe, horários e jogos futuros associados.
**Exceção:** campo inexistente (404).

### UC13 — Criar jogo
1. O utilizador preenche modalidade, data/hora, local, nível, formato, capacidade, vagas e preço.
2. Opcionalmente seleciona um campo.
3. A aplicação envia `POST /jogos`.
4. A API valida a data futura, capacidade/vagas e, se existir campo, modalidade e horário de abertura.
5. Cria o jogo e inscreve automaticamente o organizador.
**Exceção:** dados incoerentes ou campo fechado/incompatível (400).

### UC14/15 — Consultar jogos
- `GET /jogos?modalidade={id}` lista jogos abertos e futuros.
- `GET /jogos/{id}` devolve detalhe, participantes, organizador e participação do utilizador.
- Sem resultados: lista vazia; jogo inexistente: 404.

### UC16 — Inscrever-se num jogo
1. O utilizador escolhe um jogo.
2. A aplicação envia `POST /jogos/{id}/entrar`.
3. A API verifica estado, data e lotação dentro de uma transação.
4. Cria participação e código UUID de check-in; notifica o organizador.
5. Devolve o código.
**Exceções:** jogo inexistente (404), fechado/passado/lotado (409). Se já inscrito, devolve o código existente.

### UC17/18/19 — Check-in e presenças
- Participante consulta `GET /jogos/{id}/checkin`.
- Organizador envia `POST /jogos/checkin` com `{ "codigo": "<uuid>" }`.
- API valida código, identidade do organizador e utilização anterior; regista `checkin_em`.
- Organizador consulta `GET /jogos/{id}/presencas`.
**Exceções:** sem autorização (403), inexistente (404), código ambíguo ou já usado (409).

### UC20 — Painel, histórico e estatísticas
- `GET /jogos/painel`: jogos em curso, próximos e histórico.
- `GET /jogos/historico`: histórico; `tipo=organizados` ou `tipo=participados`.
- `GET /jogos/estatisticas`: contagens de jogos, participações, presenças, taxa de presença e modalidade mais praticada.

### UC21/22 — Convites
- Enviar: `POST /convites` com destinatário, modalidade e data/hora.
- Consultar: `GET /convites` separa enviados e recebidos pendentes.
- Responder: `POST /convites/{id}/aceitar` ou `/recusar`.
- A API impede auto-convite e duplicados pendentes e gera notificações.
**Exceções:** dados inválidos (400), jogador/convite inexistente (404), duplicado ou já respondido (409).

### UC23 — Avisos
- `GET /avisos` devolve os 30 mais recentes.
- `POST /avisos/lidos` marca todos como lidos.
- `POST /avisos/{id}/lido` marca um aviso.

### UC24 — Controlar partida
O organizador usa `POST /jogos/{id}/partida` para iniciar, pausar, retomar ou terminar, podendo enviar `duracao_min` e `motivo`. Estados de negócio observados: por iniciar → a decorrer ↔ pausada → terminada. Confirmar no código final as regras exatas de transição.

## Regras transversais
1. Rotas privadas exigem `Authorization: Bearer <JWT>`.
2. Palavra-passe armazenada como hash bcrypt.
3. Modalidades e disponibilidades são substituídas em transações.
4. O organizador ocupa uma vaga e fica com presença registada.
5. O check-in é confirmado pelo organizador e o código só pode ser usado uma vez.
6. As coordenadas são usadas para calcular distâncias.
7. Os casos foram derivados das rotas consultadas; confirmar os pesos do algoritmo em `backend/src/utils/compatibilidade.js` e testar os fluxos na aplicação antes da submissão.
