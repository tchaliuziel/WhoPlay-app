// Consulta base dos jogos, partilhada por /jogos e /campos.
const db = require('../db');
const { distanciaKm } = require('./compatibilidade');
const { SELECT_PARTIDA } = require('./partida');

const SELECT_JOGO = `
  SELECT j.id, j.organizador_id, o.nome AS organizador,
         j.modalidade_id, m.nome AS modalidade,
         j.data_hora, j.local_nome, j.latitude, j.longitude, j.campo_id,
         j.nivel, j.formato, j.capacidade, j.preco, j.estado,
         j.jogadores_externos +
           (SELECT COUNT(*)
            FROM jogo_participantes p
            WHERE p.jogo_id = j.id) AS ocupados${SELECT_PARTIDA}
  FROM jogos j
  JOIN modalidades m ON m.id = j.modalidade_id
  JOIN utilizadores o ON o.id = j.organizador_id`;

async function minhaPosicao(id) {
  const [linhas] = await db.query('SELECT nome, latitude, longitude FROM utilizadores WHERE id = ?', [id]);
  return linhas[0];
}

// Distância em km (1 casa decimal) entre o utilizador e um ponto; null se faltar posição.
function distanciaAte(eu, latitude, longitude) {
  if (!eu || eu.latitude === null || latitude === null || latitude === undefined) return null;
  return Math.round(distanciaKm(eu.latitude, eu.longitude, latitude, longitude) * 10) / 10;
}

function completar(jogo, eu) {
  return {
    ...jogo,
    vagas: jogo.capacidade - jogo.ocupados,
    distancia_km: distanciaAte(eu, jogo.latitude, jogo.longitude),
  };
}

module.exports = { SELECT_JOGO, minhaPosicao, completar, distanciaAte };
