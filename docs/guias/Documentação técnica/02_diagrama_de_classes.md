# WhoPlay — Diagrama de classes

O diagrama representa as entidades persistentes observadas no schema SQL e nas extensões que o backend cria no arranque.

```mermaid
classDiagram
direction LR
class Utilizador {
  +int id
  +string nome
  +string email
  +string password_hash
  +string localidade
  +decimal latitude
  +decimal longitude
  +int raio_km
  +string objetivo
  +decimal avaliacao
  +datetime criado_em
}
class Modalidade {
  +int id
  +string nome
  +string descricao
}
class UtilizadorModalidade {
  +int utilizador_id
  +int modalidade_id
  +string nivel
}
class Disponibilidade {
  +int id
  +int utilizador_id
  +int dia_semana
  +time hora_inicio
  +time hora_fim
}
class FotoPerfil {
  +int utilizador_id
  +string tipo
  +blob imagem
  +datetime atualizado_em
}
class Jogo {
  +int id
  +int organizador_id
  +int modalidade_id
  +int campo_id
  +datetime data_hora
  +string local_nome
  +decimal latitude
  +decimal longitude
  +string nivel
  +string formato
  +int capacidade
  +int jogadores_externos
  +decimal preco
  +string estado
  +string partida_estado
}
class JogoParticipante {
  +int jogo_id
  +int utilizador_id
  +datetime entrou_em
  +string codigo_checkin
  +datetime checkin_em
}
class Convite {
  +int id
  +int remetente_id
  +int destinatario_id
  +int modalidade_id
  +datetime data_hora
  +string estado
  +datetime criado_em
  +datetime respondido_em
}
class Notificacao {
  +int id
  +int utilizador_id
  +string titulo
  +string detalhe
  +boolean lida
  +datetime criado_em
}
class Campo {
  +int id
  +string nome
  +string morada
  +string localidade
  +decimal latitude
  +decimal longitude
  +string tipo
  +string piso
  +decimal preco_hora
  +string telefone
  +decimal avaliacao
  +string descricao
}
class CampoModalidade {
  +int campo_id
  +int modalidade_id
}
class CampoHorario {
  +int id
  +int campo_id
  +int dia_semana
  +time abre
  +time fecha
}
Utilizador "1" --> "0..*" Disponibilidade
Utilizador "1" --> "0..1" FotoPerfil
Utilizador "1" --> "0..*" UtilizadorModalidade
Modalidade "1" --> "0..*" UtilizadorModalidade
Utilizador "1" --> "0..*" Jogo : organiza
Modalidade "1" --> "0..*" Jogo
Campo "0..1" --> "0..*" Jogo
Utilizador "1" --> "0..*" JogoParticipante
Jogo "1" --> "1..*" JogoParticipante
Utilizador "1" --> "0..*" Convite : remetente
Utilizador "1" --> "0..*" Convite : destinatario
Modalidade "1" --> "0..*" Convite
Utilizador "1" --> "0..*" Notificacao
Campo "1" --> "0..*" CampoHorario
Campo "1" --> "0..*" CampoModalidade
Modalidade "1" --> "0..*" CampoModalidade
```

## Responsabilidades
| Classe | Responsabilidade |
|---|---|
| Utilizador | Conta, localização, objetivo e raio de pesquisa. |
| Modalidade | Catálogo de desportos. |
| UtilizadorModalidade | Associação N:N entre utilizador e modalidade, com nível. |
| Disponibilidade | Intervalos semanais de prática. |
| FotoPerfil | Imagem associada a um utilizador. |
| Jogo | Evento desportivo criado por um utilizador. |
| JogoParticipante | Inscrição e dados de check-in. |
| Convite | Convite entre dois utilizadores. |
| Notificacao | Aviso dirigido a um utilizador. |
| Campo | Instalação desportiva. |
| CampoModalidade | Modalidades praticáveis num campo. |
| CampoHorario | Horário semanal de um campo. |

## Domínios
- Nível: `Iniciante`, `Intermédio`, `Avançado`.
- Objetivo: `Jogos amigáveis`, `Jogos competitivos`, `Treino`.
- Formato: `Amigável`, `Competitivo`.
- Estado do jogo: `aberto`, `cancelado`, `terminado`.
- Estado do convite: `pendente`, `aceite`, `recusado`.
- Tipo de campo: `Interior`, `Exterior`.

## Extensões criadas pelo backend
O módulo de campos cria `campos`, `campo_modalidades`, `campo_horarios` e acrescenta `jogos.campo_id`. O utilitário de partida acrescenta `partida_estado`, `partida_inicio`, `partida_duracao_min`, `partida_pausa_inicio`, `partida_pausa_seg`, `partida_fim` e `partida_motivo`. O módulo de fotografias garante `fotos_perfil`.

**Nota:** o diagrama é lógico e inclui extensões detetadas no backend. Consolidar estas alterações no script SQL final para garantir que o modelo e a instalação coincidem.
