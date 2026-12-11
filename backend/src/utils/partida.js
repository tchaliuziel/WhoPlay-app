// Estado da partida de um jogo: por iniciar → a decorrer ⇄ pausada → terminada.
// As colunas são acrescentadas à tabela `jogos` no arranque, se faltarem.
const db = require('../db');

const COLUNAS = [
  ['partida_estado', "VARCHAR(12) NULL"],
  ['partida_inicio', 'DATETIME NULL'],
  ['partida_duracao_min', 'SMALLINT NULL'],
  ['partida_pausa_inicio', 'DATETIME NULL'],
  ['partida_pausa_seg', 'INT NOT NULL DEFAULT 0'],
  ['partida_fim', 'DATETIME NULL'],
  ['partida_motivo', 'VARCHAR(120) NULL'],
];

async function garantirColunasPartida() {
  const [existentes] = await db.query(
    `SELECT COLUMN_NAME AS nome FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jogos'`,
  );
  const nomes = new Set(existentes.map((c) => c.nome));
  for (const [nome, tipo] of COLUNAS) {
    if (!nomes.has(nome)) await db.query(`ALTER TABLE jogos ADD COLUMN ${nome} ${tipo}`);
  }
  // O organizador não tem QR Code: conta sempre como presente.
  await db.query(
    `UPDATE jogo_participantes p
     JOIN jogos j ON j.id = p.jogo_id AND j.organizador_id = p.utilizador_id
     SET p.checkin_em = COALESCE(j.partida_inicio, LEAST(j.data_hora, NOW()))
     WHERE p.checkin_em IS NULL`,
  );
}

// Campos a juntar ao SELECT dos jogos. O tempo decorrido é calculado no
// MySQL para não depender do fuso horário do telemóvel.
const SELECT_PARTIDA = `,
  COALESCE(j.partida_estado, 'por_iniciar') AS partida_estado,
  j.partida_duracao_min,
  j.partida_motivo,
  CASE WHEN j.partida_inicio IS NULL THEN 0
       ELSE GREATEST(0, TIMESTAMPDIFF(SECOND, j.partida_inicio,
              COALESCE(j.partida_fim, j.partida_pausa_inicio, NOW())) - j.partida_pausa_seg)
  END AS partida_decorrido_seg`;

module.exports = { garantirColunasPartida, SELECT_PARTIDA };
