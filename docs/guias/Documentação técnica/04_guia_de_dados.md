# WhoPlay — Guia de dados

## 1. Objetivo
Este guia descreve a organização e utilização dos dados da base `whoplay`, que suporta contas, preferências desportivas, disponibilidade, jogadores, jogos, inscrições, check-in, convites, notificações e campos.

## 2. Ambiente
- MySQL 8 ou MariaDB 10.4+.
- Base de dados `whoplay`, charset `utf8mb4`, motor InnoDB.
- Backend Node.js com `mysql2/promise`.
- Configuração por variáveis de ambiente em `backend/.env`; não versionar credenciais.

**Atenção:** `database/schema.sql` começa por `DROP DATABASE IF EXISTS whoplay`. Só executar numa instalação de teste sem dados a preservar.

## 3. Organização lógica
| Área | Tabelas | Finalidade |
|---|---|---|
| Conta/perfil | `utilizadores`, `fotos_perfil` | Identidade, localização e fotografia. |
| Preferências | `modalidades`, `utilizador_modalidades`, `disponibilidades` | Desportos, nível e horários. |
| Jogos | `jogos`, `jogo_participantes` | Criação, inscrição, lotação e presença. |
| Comunicação | `convites`, `notificacoes` | Convites e avisos. |
| Instalações | `campos`, `campo_modalidades`, `campo_horarios` | Locais e horários. |

## 4. Percurso dos dados
1. Registo/login cria ou valida conta em `utilizadores` e emite JWT.
2. O utilizador configura modalidades em `utilizador_modalidades` e disponibilidade em `disponibilidades`.
3. A pesquisa de jogadores cruza modalidade, nível, disponibilidade e localização.
4. A aplicação consulta campos e horários.
5. A criação de jogo insere em `jogos` e cria participação do organizador em `jogo_participantes`.
6. A inscrição de outro utilizador cria participação e código de check-in.
7. O organizador valida o código e a API atualiza `checkin_em`.
8. Convites e eventos relevantes geram registos em `notificacoes`.

## 5. Domínios
- Nível: `Iniciante`, `Intermédio`, `Avançado`.
- Objetivo: `Jogos amigáveis`, `Jogos competitivos`, `Treino`.
- Formato: `Amigável`, `Competitivo`.
- Estado do jogo: `aberto`, `cancelado`, `terminado`.
- Estado do convite: `pendente`, `aceite`, `recusado`.
- Campo: `Interior` ou `Exterior`.
- Dia da semana: 1=segunda-feira até 7=domingo.

## 6. Dados de demonstração
O módulo de campos contém uma lista de instalações demonstrativas, inserida apenas quando a tabela `campos` está vazia. Os nomes, moradas, contactos, preços e avaliações desse conjunto não devem ser apresentados como informação comercial verificada. Contas de teste devem usar dados fictícios e não conter palavras-passe reais nem informação pessoal de terceiros.

## 7. Regras de qualidade
- Email único por utilizador.
- Latitude entre -90 e 90; longitude entre -180 e 180.
- Horário final posterior ao inicial.
- Capacidade de jogo entre 2 e 30 no schema base.
- Um utilizador só pode ter uma inscrição por jogo (chave composta).
- Código de check-in único.
- Remetente e destinatário de convite diferentes.
- Chaves estrangeiras devem apontar para registos existentes.

## 8. Privacidade e segurança
`password_hash` guarda hash bcrypt. Rotas privadas exigem JWT. Fotografias são BLOB. Localização deve ser usada apenas para a finalidade de descoberta/distância, com informação clara ao utilizador. Dados de teste devem ser anonimizados ou removidos antes de publicação.

## 9. Consultas de exploração
```sql
SELECT COUNT(*) AS total_utilizadores FROM utilizadores;

SELECT m.nome, COUNT(um.utilizador_id) AS praticantes
FROM modalidades m
LEFT JOIN utilizador_modalidades um ON um.modalidade_id=m.id
GROUP BY m.id,m.nome ORDER BY praticantes DESC;

SELECT estado, COUNT(*) AS total FROM jogos GROUP BY estado;

SELECT id,data_hora,local_nome,capacidade
FROM jogos WHERE estado='aberto' AND data_hora>NOW()
ORDER BY data_hora;

SELECT j.id,j.local_nome,COUNT(p.utilizador_id) AS inscritos,
       SUM(p.checkin_em IS NOT NULL) AS presencas
FROM jogos j LEFT JOIN jogo_participantes p ON p.jogo_id=j.id
GROUP BY j.id,j.local_nome;

SELECT estado,COUNT(*) AS total FROM convites GROUP BY estado;
```

## 10. Limitação a resolver
As tabelas de campos e colunas de partida são criadas dinamicamente pelo backend e não estão todas no `schema.sql` atual. A instalação final deve ser reproduzível apenas com os scripts SQL versionados, sem depender de um arranque anterior da API.
