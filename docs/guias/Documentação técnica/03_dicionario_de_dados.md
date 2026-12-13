# WhoPlay — Dicionário de dados

**SGBD:** MySQL 8 / MariaDB 10.4+ · **Base:** `whoplay` · **Charset:** `utf8mb4` · **Motor:** InnoDB.

## Convenções
PK = chave primária; FK = chave estrangeira; NN = NOT NULL; UQ = UNIQUE; AI = AUTO_INCREMENT. `CASCADE` elimina dependentes; `SET NULL` remove a associação sem apagar o registo filho.

## `utilizadores`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| nome | VARCHAR(80) | NN | Nome apresentado. |
| email | VARCHAR(120) | NN, UQ | Email de autenticação. |
| password_hash | VARCHAR(255) | NN | Hash bcrypt. |
| localidade | VARCHAR(80) | NULL | Localidade. |
| latitude | DECIMAL(9,6) | NULL | Latitude. |
| longitude | DECIMAL(9,6) | NULL | Longitude. |
| raio_km | TINYINT UNSIGNED | NN, DEFAULT 5 | Raio de pesquisa. |
| objetivo | ENUM | NN, DEFAULT 'Jogos amigáveis' | Jogos amigáveis, Jogos competitivos ou Treino. |
| avaliacao | DECIMAL(2,1) | NULL | Avaliação do utilizador. |
| criado_em | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Criação da conta. |

## `modalidades`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | TINYINT UNSIGNED | PK, NN, AI | Identificador. |
| nome | VARCHAR(40) | NN, UQ | Nome da modalidade. |
| descricao | VARCHAR(60) | NN | Descrição curta. |

## `utilizador_modalidades`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| utilizador_id | INT UNSIGNED | PK composta, FK, NN | Utilizador. |
| modalidade_id | TINYINT UNSIGNED | PK composta, FK, NN | Modalidade. |
| nivel | ENUM | NN, DEFAULT 'Iniciante' | Iniciante, Intermédio ou Avançado. |

## `disponibilidades`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador do intervalo. |
| utilizador_id | INT UNSIGNED | FK, NN | Proprietário. |
| dia_semana | TINYINT UNSIGNED | NN, CHECK 1–7 | 1=segunda; 7=domingo. |
| hora_inicio | TIME | NN | Início. |
| hora_fim | TIME | NN, CHECK > início | Fim. |

Índice `idx_disp_utilizador(utilizador_id,dia_semana)`; FK em cascata.

## `fotos_perfil`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| utilizador_id | INT UNSIGNED | PK, FK, NN | Um registo por utilizador. |
| tipo | VARCHAR(20) | NN | MIME type JPEG, PNG ou WebP. |
| imagem | MEDIUMBLOB | NN | Bytes da imagem. |
| atualizado_em | DATETIME | NN, ON UPDATE | Data da última alteração. |

Criada/garantida pelo módulo `backend/src/routes/fotos.js`; upload limitado a 5 MB.

## `jogos`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| organizador_id | INT UNSIGNED | FK, NN | Criador do jogo. |
| modalidade_id | TINYINT UNSIGNED | FK, NN | Modalidade. |
| data_hora | DATETIME | NN | Data/hora prevista. |
| local_nome | VARCHAR(100) | NN | Local textual. |
| latitude | DECIMAL(9,6) | NULL | Latitude. |
| longitude | DECIMAL(9,6) | NULL | Longitude. |
| nivel | ENUM | NN | Iniciante, Intermédio ou Avançado. |
| formato | ENUM | NN, DEFAULT 'Amigável' | Amigável ou Competitivo. |
| capacidade | TINYINT UNSIGNED | NN, CHECK 2–30 | Lotação total. |
| jogadores_externos | TINYINT UNSIGNED | NN, DEFAULT 0 | Pessoas já confirmadas fora da app. |
| preco | DECIMAL(6,2) | NN, DEFAULT 0 | Preço. |
| estado | ENUM | NN, DEFAULT 'aberto' | aberto, cancelado ou terminado. |
| criado_em | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Criação. |
| campo_id | INT UNSIGNED | NULL, FK | Campo opcional; acrescentado pelo backend. |

Índice `idx_jogos_data(data_hora)`. `campo_id` referencia `campos(id)` com `ON DELETE SET NULL`.

### Colunas operacionais acrescentadas pelo backend
| Campo | Tipo | Descrição |
|---|---|---|
| partida_estado | VARCHAR(12) NULL | Estado operacional. |
| partida_inicio | DATETIME NULL | Início da partida. |
| partida_duracao_min | SMALLINT NULL | Duração definida. |
| partida_pausa_inicio | DATETIME NULL | Início da pausa atual. |
| partida_pausa_seg | INT NN DEFAULT 0 | Segundos acumulados em pausa. |
| partida_fim | DATETIME NULL | Fim da partida. |
| partida_motivo | VARCHAR(120) NULL | Motivo associado. |

## `jogo_participantes`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| jogo_id | INT UNSIGNED | PK composta, FK, NN | Jogo. |
| utilizador_id | INT UNSIGNED | PK composta, FK, NN | Participante. |
| entrou_em | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Data da inscrição. |
| codigo_checkin | CHAR(36) | NN, UQ | Código UUID. |
| checkin_em | DATETIME | NULL | Data da confirmação de presença. |

## `convites`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| remetente_id | INT UNSIGNED | FK, NN | Quem envia. |
| destinatario_id | INT UNSIGNED | FK, NN | Quem recebe. |
| modalidade_id | TINYINT UNSIGNED | FK, NN | Modalidade proposta. |
| data_hora | DATETIME | NN | Data/hora proposta. |
| estado | ENUM | NN, DEFAULT 'pendente' | pendente, aceite ou recusado. |
| criado_em | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Criação. |
| respondido_em | DATETIME | NULL | Resposta. |

CHECK impede remetente igual ao destinatário; índice `idx_conv_destinatario(destinatario_id,estado)`.

## `notificacoes`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| utilizador_id | INT UNSIGNED | FK, NN | Destinatário. |
| titulo | VARCHAR(150) | NN | Título. |
| detalhe | VARCHAR(150) | NN, DEFAULT '' | Complemento. |
| lida | BOOLEAN | NN, DEFAULT FALSE | Estado de leitura. |
| criado_em | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Criação. |

Índice `idx_notif_utilizador(utilizador_id,lida)`.

## `campos`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| nome | VARCHAR(100) | NN, UQ | Nome do campo. |
| morada | VARCHAR(150) | NN, DEFAULT '' | Morada. |
| localidade | VARCHAR(80) | NN, DEFAULT '' | Localidade. |
| latitude | DECIMAL(9,6) | NULL | Latitude. |
| longitude | DECIMAL(9,6) | NULL | Longitude. |
| tipo | ENUM('Interior','Exterior') | NN | Tipo de instalação. |
| piso | VARCHAR(40) | NN, DEFAULT '' | Piso. |
| preco_hora | DECIMAL(6,2) | NN, DEFAULT 0 | Preço/hora. |
| telefone | VARCHAR(20) | NULL | Contacto. |
| avaliacao | DECIMAL(2,1) | NULL | Avaliação. |
| descricao | VARCHAR(255) | NN, DEFAULT '' | Descrição. |

## `campo_modalidades`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| campo_id | INT UNSIGNED | PK composta, FK, NN | Campo. |
| modalidade_id | TINYINT UNSIGNED | PK composta, FK, NN | Modalidade suportada. |

## `campo_horarios`
| Campo | Tipo | Restrições | Descrição |
|---|---|---|---|
| id | INT UNSIGNED | PK, NN, AI | Identificador. |
| campo_id | INT UNSIGNED | FK, NN | Campo. |
| dia_semana | TINYINT UNSIGNED | NN, CHECK 1–7 | Dia da semana. |
| abre | TIME | NN | Abertura. |
| fecha | TIME | NN | Fecho. |

## Relações principais
- `utilizadores` 1:N `disponibilidades`, `notificacoes`, `jogos` (como organizador).
- `utilizadores` 1:0..1 `fotos_perfil`.
- `utilizadores` N:N `modalidades` via `utilizador_modalidades`.
- `jogos` N:N `utilizadores` via `jogo_participantes`.
- `campos` N:N `modalidades` via `campo_modalidades`.
- `campos` 1:N `campo_horarios` e 1:N opcional `jogos`.
- `convites` referencia dois utilizadores e uma modalidade.

## Nota de consistência
O `database/schema.sql` observado ainda não contém as tabelas `campos`, `campo_modalidades`, `campo_horarios`, a coluna `jogos.campo_id` nem as colunas de partida. O backend cria-as dinamicamente. Antes da entrega, consolidar tudo no script de criação. O schema atual contém `DROP DATABASE IF EXISTS whoplay`; não o executar sobre dados a preservar.
