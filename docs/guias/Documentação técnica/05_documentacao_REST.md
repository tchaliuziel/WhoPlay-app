# WhoPlay — Documentação REST

**Base URL local:** `http://localhost:3000`  
**Formato geral:** JSON. Upload/consulta de fotografia utiliza bytes binários.  
**Autenticação:** JWT Bearer.

## Convenções
Rotas privadas exigem `Authorization: Bearer <token>`. Rotas públicas: `/`, `/saude`, `/auth/*`, `GET /modalidades` e `GET /fotos/:id`. Erros usam `{ "erro": "mensagem" }`.

| HTTP | Significado |
|---|---|
| 200 | Sucesso |
| 201 | Recurso criado |
| 400 | Dados inválidos |
| 401 | Não autenticado/credenciais incorretas |
| 403 | Sem autorização |
| 404 | Recurso não encontrado |
| 409 | Conflito |
| 413 | Imagem demasiado grande |
| 500 | Erro interno |

## Saúde
- `GET /` — `{ "app":"WhoPlay API", "estado":"ok" }`.
- `GET /saude` — verifica ligação à BD; `{ "api":"ok", "base_de_dados":"ok" }`.

## Autenticação — `/auth`
- `POST /auth/registo` — body `{ "nome":"Ana", "email":"ana@example.test", "password":"12345678" }`; resposta 201 com `token` e `utilizador{id,nome,email}`. Password mínimo 8 caracteres; email duplicado 409.
- `POST /auth/login` — body `{ "email":"ana@example.test", "password":"..." }`; resposta token e utilizador; credenciais inválidas 401.
- `GET /auth/eu` — exige JWT; devolve id, nome e email.

## Modalidades
- `GET /modalidades` — público; lista `{id,nome,descricao}`.

## Perfil — exige JWT
- `GET /perfil` — perfil, modalidades, disponibilidade e `foto_versao`.
- `PUT /perfil` — atualiza parcialmente `nome`, `localidade`, `latitude`, `longitude`, `raio_km`, `objetivo`. Exemplo:
```json
{"nome":"Ana Silva","localidade":"Lisboa","latitude":38.72,"longitude":-9.14,"raio_km":10,"objetivo":"Jogos amigáveis"}
```
- `PUT /perfil/modalidades` — substitui lista:
```json
{"modalidades":[{"modalidade_id":1,"nivel":"Intermédio"}]}
```
- `PUT /perfil/disponibilidade` — substitui lista:
```json
{"disponibilidade":[{"dia_semana":2,"hora_inicio":"18:00","hora_fim":"20:00"}]}
```
- `PUT /perfil/foto` — corpo binário JPG/PNG/WebP, máximo 5 MB.
- `DELETE /perfil/foto` — remove foto.
- `GET /fotos/{id}` — público; devolve bytes e MIME type da fotografia.

## Jogadores — exige JWT
- `GET /jogadores?modalidade={id}&raio={km}` — lista jogadores compatíveis e estatísticas; modalidade predefinida 1; localização do utilizador autenticado tem de estar definida.
- `GET /jogadores/{id}?modalidade={id}` — detalhe/compatibilidade de um jogador na modalidade; não encontrado 404.

## Campos — exige JWT
- `GET /campos?modalidade={id}&aberto=1&data=AAAA-MM-DDTHH:mm` — filtros opcionais; devolve campos, modalidades, distância, horário, estado de abertura e jogos futuros.
- `GET /campos/{id}` — detalhe, horários semanais e até 10 jogos futuros abertos.

## Jogos — exige JWT
- `GET /jogos?modalidade={id}` — lista jogos abertos e futuros; filtro opcional.
- `GET /jogos/painel` — `{ "a_decorrer":[], "proximos":[], "historico":[] }`.
- `GET /jogos/historico?tipo=organizados|participados` — histórico; sem tipo devolve jogos organizados e participados; resposta `{total,jogos}`.
- `GET /jogos/estatisticas` — indicadores de jogos, participações, presenças, taxa de presença e modalidade mais praticada.
- `GET /jogos/{id}` — detalhe e participantes.
- `POST /jogos` — cria jogo. Exemplo:
```json
{
 "modalidade_id":1,"data_hora":"2027-01-20T18:00:00",
 "local_nome":"Pavilhão de exemplo","nivel":"Intermédio",
 "capacidade":8,"vagas_abertas":7,"formato":"Amigável","preco":5.0
}
```
Resposta 201 `{ "id": 45 }`. `formato`, `preco`, coordenadas e `campo_id` são opcionais no código consultado. Data futura; organizador ocupa um lugar.
- `POST /jogos/{id}/entrar` — inscreve; resposta 201 `{ "codigo_checkin":"<uuid>" }`. Se já inscrito, devolve código existente.
- `GET /jogos/{id}/checkin` — código do participante e data de check-in; organizador recebe 409; não inscrito 404.
- `POST /jogos/checkin` — body `{ "codigo":"<uuid-ou-prefixo>" }`; apenas organizador; confirma presença. Erros 400/403/404/409.
- `GET /jogos/{id}/presencas` — apenas organizador; lista participantes e totais; erros 403/404.
- `POST /jogos/{id}/partida` — controlo de partida, com `acao` e opcionais `duracao_min` e `motivo`. Confirmar valores e transições na rota final.

## Convites — exige JWT
- `GET /convites` — devolve `enviados` e `recebidos` pendentes.
- `POST /convites` — body `{ "destinatario_id":8, "modalidade_id":1, "data_hora":"2027-01-20T18:00:00" }`; resposta 201 com id e mensagem. Não permite auto-convite nem duplicados pendentes.
- `POST /convites/{id}/aceitar` — aceita convite recebido pendente.
- `POST /convites/{id}/recusar` — recusa convite recebido pendente.

## Avisos — exige JWT
- `GET /avisos` — até 30 avisos recentes.
- `POST /avisos/lidos` — marca todos como lidos.
- `POST /avisos/{id}/lido` — marca aviso específico como lido.

## Exemplo autenticado
```bash
curl -X GET "http://localhost:3000/perfil" \
  -H "Authorization: Bearer <JWT>"
```

## Configuração
`PORT`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `DB_SSL`, `DB_SSL_CA`, `JWT_SECRET`, `JWT_EXPIRES_IN`. Não publicar `.env`, credenciais ou tokens. Produção deve usar HTTPS, segredo forte e CORS restrito.

## Pendências de validação
Esta especificação foi derivada das rotas e do cliente API consultados. Confirmar integralmente o final de `jogos.js`, sobretudo gestão de partida e eventuais rotas adicionais, e testar exemplos na API antes da submissão.
