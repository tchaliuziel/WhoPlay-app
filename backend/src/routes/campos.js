// =============================================================
// WhoPlay — Campos e locais para praticar desporto
// GET /campos               lista (filtros: ?modalidade=1&aberto=1)
// GET /campos/:id           detalhe com horário semanal e próximos jogos
// =============================================================

const express = require('express');
const db = require('../db');
const { ErroApi } = require('../utils/erros');
const { SELECT_JOGO, minhaPosicao, completar, distanciaAte } = require('../utils/consulta-jogos');

const router = express.Router();

const DIAS = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

// "08:00:00" → minutos desde a meia-noite
const minutos = (hora) => Number(hora.slice(0, 2)) * 60 + Number(hora.slice(3, 5));
const hhmm = (hora) => hora.slice(0, 5);

// Dia da semana no formato da BD (1 = segunda … 7 = domingo)
const diaSemana = (data) => ((data.getDay() + 6) % 7) + 1;

/// Está aberto na data/hora indicada? (o jogo tem de começar antes de fechar)
function abertoEm(horarios, data) {
  const dia = diaSemana(data);
  const agora = data.getHours() * 60 + data.getMinutes();
  return horarios.some((h) => h.dia_semana === dia && minutos(h.abre) <= agora && agora < minutos(h.fecha));
}

// Estado de agora: aberto/fechado e a frase que a app mostra.
function estadoAgora(horarios, agora = new Date()) {
  const dia = diaSemana(agora);
  const min = agora.getHours() * 60 + agora.getMinutes();
  const hoje = horarios.filter((h) => h.dia_semana === dia).sort((a, b) => minutos(a.abre) - minutos(b.abre));
  const atual = hoje.find((h) => minutos(h.abre) <= min && min < minutos(h.fecha));
  if (atual) {
    return { aberto_agora: true, estado: `Aberto · fecha às ${hhmm(atual.fecha)}` };
  }
  const maisLogo = hoje.find((h) => minutos(h.abre) > min);
  if (maisLogo) return { aberto_agora: false, estado: `Fechado · abre às ${hhmm(maisLogo.abre)}` };
  for (let k = 1; k <= 7; k++) {
    const d = ((dia - 1 + k) % 7) + 1;
    const prox = horarios.filter((h) => h.dia_semana === d).sort((a, b) => minutos(a.abre) - minutos(b.abre))[0];
    if (prox) {
      const quando = k === 1 ? 'amanhã' : DIAS[d - 1];
      return { aberto_agora: false, estado: `Fechado · abre ${quando} às ${hhmm(prox.abre)}` };
    }
  }
  return { aberto_agora: false, estado: 'Sem horário' };
}

async function carregarExtras(ids) {
  if (ids.length === 0) return { mods: [], horas: [], jogos: [] };
  const [mods] = await db.query(
    `SELECT cm.campo_id, m.id, m.nome FROM campo_modalidades cm
     JOIN modalidades m ON m.id = cm.modalidade_id WHERE cm.campo_id IN (?) ORDER BY m.id`,
    [ids],
  );
  const [horas] = await db.query(
    'SELECT campo_id, dia_semana, abre, fecha FROM campo_horarios WHERE campo_id IN (?) ORDER BY dia_semana, abre',
    [ids],
  );
  const [jogos] = await db.query(
    `SELECT campo_id, COUNT(*) AS n FROM jogos
     WHERE campo_id IN (?) AND estado = 'aberto' AND data_hora > NOW() GROUP BY campo_id`,
    [ids],
  );
  return { mods, horas, jogos };
}

function montar(campo, extras, eu) {
  const horarios = extras.horas.filter((h) => h.campo_id === campo.id);
  const hoje = horarios.filter((h) => h.dia_semana === diaSemana(new Date()));
  const distancia = distanciaAte(eu, campo.latitude, campo.longitude);
  return {
    ...campo,
    modalidades: extras.mods.filter((m) => m.campo_id === campo.id).map(({ id, nome }) => ({ id, nome })),
    distancia_km: distancia,
    horario_hoje: hoje.length ? hoje.map((h) => `${hhmm(h.abre)} – ${hhmm(h.fecha)}`).join(', ') : null,
    jogos_marcados: Number(extras.jogos.find((j) => j.campo_id === campo.id)?.n ?? 0),
    recomendado: (campo.avaliacao ?? 0) >= 4.5 && (distancia === null || distancia <= 5),
    ...estadoAgora(horarios),
    _horarios: horarios,
  };
}

// =============================================================
// LISTAR CAMPOS — os mais perto primeiro
// GET /campos?modalidade=1&aberto=1&data=2026-12-09T10:00
// `data`: se vier, acrescenta `aberto_na_data` (para escolher o campo de um jogo)
// =============================================================
router.get('/', async (req, res) => {
  const modalidade = Number(req.query.modalidade) || null;
  const [campos] = await db.query(
    `SELECT c.* FROM campos c
     ${modalidade ? 'WHERE EXISTS (SELECT 1 FROM campo_modalidades cm WHERE cm.campo_id = c.id AND cm.modalidade_id = ?)' : ''}
     ORDER BY c.nome`,
    modalidade ? [modalidade] : [],
  );
  const eu = await minhaPosicao(req.utilizadorId);
  const extras = await carregarExtras(campos.map((c) => c.id));
  const data = req.query.data ? new Date(String(req.query.data)) : null;

  let lista = campos.map((c) => {
    const { _horarios, ...campo } = montar(c, extras, eu);
    if (data && !Number.isNaN(data.getTime())) campo.aberto_na_data = abertoEm(_horarios, data);
    return campo;
  });
  if (req.query.aberto === '1') lista = lista.filter((c) => c.aberto_agora);
  lista.sort((a, b) => (a.distancia_km ?? 999) - (b.distancia_km ?? 999));
  res.json(lista);
});

// =============================================================
// DETALHE DE UM CAMPO
// GET /campos/1
// =============================================================
router.get('/:id', async (req, res) => {
  const id = Number(req.params.id);
  const [campos] = await db.query('SELECT * FROM campos WHERE id = ?', [id]);
  if (campos.length === 0) throw new ErroApi(404, 'Campo não encontrado.');

  const eu = await minhaPosicao(req.utilizadorId);
  const extras = await carregarExtras([id]);
  const { _horarios, ...campo } = montar(campos[0], extras, eu);

  const [jogos] = await db.query(
    `${SELECT_JOGO} WHERE j.campo_id = ? AND j.estado = 'aberto' AND j.data_hora > NOW() ORDER BY j.data_hora LIMIT 10`,
    [id],
  );
  const [minhas] = await db.query('SELECT jogo_id FROM jogo_participantes WHERE utilizador_id = ?', [req.utilizadorId]);
  const inscrito = new Set(minhas.map((m) => m.jogo_id));

  res.json({
    ...campo,
    horarios: _horarios.map((h) => ({ dia_semana: h.dia_semana, abre: hhmm(h.abre), fecha: hhmm(h.fecha) })),
    jogos: jogos.map((j) => ({ ...completar(j, eu), eu_participo: inscrito.has(j.id) })),
  });
});

// =============================================================
// Tabelas dos campos: criadas no arranque se ainda não existirem,
// com alguns campos de exemplo na zona de Lisboa.
// =============================================================
const CAMPOS_EXEMPLO = [
  // nome, morada, localidade, lat, lng, tipo, piso, preço/hora, telefone, avaliação, descrição, modalidades, horário
  ['Padel Club X', 'Rua do Padel 12', 'Moscavide', 38.7574, -9.103, 'Interior', 'Relva sintética', 24, '218 000 101', 4.7,
    '4 courts cobertos, balneários e aluguer de raquetes.', ['Padel'], { '1-5': ['08:00', '23:00'], 6: ['09:00', '21:00'], 7: ['09:00', '14:00'] }],
  ['Padel Parque das Nações', 'Passeio do Tejo 3', 'Parque das Nações', 38.7683, -9.0948, 'Exterior', 'Relva sintética', 20, '218 000 102', 4.5,
    'Courts ao ar livre junto ao rio, com iluminação noturna.', ['Padel'], { '1-7': ['07:00', '23:30'] }],
  ['Clube de Ténis Alvalade', 'Av. dos Campos 40', 'Alvalade', 38.7531, -9.1445, 'Exterior', 'Terra batida', 14, '218 000 103', 4.6,
    '6 campos de terra batida e 2 rápidos. Escola para todas as idades.', ['Ténis'], { '1-5': ['08:00', '22:00'], '6-7': ['08:00', '20:00'] }],
  ['Lisboa Racket Centre', 'Rua das Raquetes 7', 'Lumiar', 38.7522, -9.159, 'Interior', 'Piso rápido', 26, '218 000 104', 4.8,
    'Centro coberto com padel e ténis, bar e estacionamento.', ['Padel', 'Ténis'], { '1-5': ['07:00', '00:00'], '6-7': ['08:00', '22:00'] }],
  ['Campo de Futebol de Moscavide', 'Rua do Estádio 1', 'Moscavide', 38.7795, -9.101, 'Exterior', 'Relva sintética', 60, '218 000 105', 4.3,
    'Campo de 7 e de 11 com balneários. Iluminação até às 23h.', ['Futebol'], { '1-5': ['17:00', '23:00'], '6-7': ['09:00', '20:00'] }],
  ['Arena 5 Olivais', 'Rua da Arena 22', 'Olivais', 38.769, -9.114, 'Interior', 'Relva sintética', 45, '218 000 106', 4.6,
    'Três campos de futebol 5 cobertos. Ideal para jogos à noite.', ['Futebol'], { '1-5': ['10:00', '00:00'], '6-7': ['09:00', '00:00'] }],
  ['Complexo Desportivo da Encarnação', 'Av. da Encarnação 90', 'Encarnação', 38.784, -9.118, 'Exterior', 'Relva natural', 80, '218 000 107', 4.4,
    'Campo de futebol 11, pista de atletismo e courts de ténis.', ['Futebol', 'Ténis', 'Running'], { '1-6': ['08:00', '22:00'] }],
  ['Pavilhão Municipal de Marvila', 'Rua do Pavilhão 5', 'Marvila', 38.743, -9.106, 'Interior', 'Madeira', 35, '218 000 108', 4.2,
    'Pavilhão com marcações de basquetebol e voleibol.', ['Basquetebol', 'Voleibol'], { '1-5': ['09:00', '22:00'], 6: ['10:00', '18:00'] }],
  ['Quadra do Parque Tejo', 'Parque Tejo', 'Parque das Nações', 38.786, -9.092, 'Exterior', 'Betão', 0, null, 4.5,
    'Campo público de basquetebol 3x3, gratuito.', ['Basquetebol'], { '1-7': ['07:00', '22:00'] }],
  ['Praia do Tejo Voleibol', 'Doca dos Olivais', 'Parque das Nações', 38.765, -9.093, 'Exterior', 'Areia', 12, '218 000 110', 4.7,
    'Dois campos de voleibol de praia com rede e iluminação.', ['Voleibol'], { '1-7': ['09:00', '21:00'] }],
  ['Academia de Lutas Oriente', 'Rua do Oriente 15', 'Parque das Nações', 38.766, -9.099, 'Interior', 'Tatami', 10, '218 000 111', 4.9,
    'Tatami aberto para treinos livres de BJJ.', ['BJJ'], { '1-5': ['07:00', '22:00'], 6: ['10:00', '13:00'] }],
  ['Ginásio Fit Olivais', 'Rua da Força 3', 'Olivais', 38.771, -9.118, 'Interior', 'Ginásio', 0, '218 000 112', 4.1,
    'Sala de musculação e cardio. Entrada com plano diário.', ['Ginásio'], { '1-5': ['06:30', '23:00'], '6-7': ['08:00', '20:00'] }],
];

function diasDe(chave) {
  const [a, b] = String(chave).split('-').map(Number);
  const fim = b || a;
  const dias = [];
  for (let d = a; d <= fim; d++) dias.push(d);
  return dias;
}

async function garantirTabelasCampos() {
  await db.query(`
    CREATE TABLE IF NOT EXISTS campos (
      id          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
      nome        VARCHAR(100)  NOT NULL,
      morada      VARCHAR(150)  NOT NULL DEFAULT '',
      localidade  VARCHAR(80)   NOT NULL DEFAULT '',
      latitude    DECIMAL(9,6)  NULL,
      longitude   DECIMAL(9,6)  NULL,
      tipo        ENUM('Interior','Exterior') NOT NULL DEFAULT 'Exterior',
      piso        VARCHAR(40)   NOT NULL DEFAULT '',
      preco_hora  DECIMAL(6,2)  NOT NULL DEFAULT 0,
      telefone    VARCHAR(20)   NULL,
      avaliacao   DECIMAL(2,1)  NULL,
      descricao   VARCHAR(255)  NOT NULL DEFAULT '',
      PRIMARY KEY (id),
      UNIQUE KEY uq_campos_nome (nome)
    ) ENGINE=InnoDB`);
  await db.query(`
    CREATE TABLE IF NOT EXISTS campo_modalidades (
      campo_id       INT UNSIGNED     NOT NULL,
      modalidade_id  TINYINT UNSIGNED NOT NULL,
      PRIMARY KEY (campo_id, modalidade_id),
      CONSTRAINT fk_cm_campo FOREIGN KEY (campo_id) REFERENCES campos (id) ON DELETE CASCADE,
      CONSTRAINT fk_cm_modalidade FOREIGN KEY (modalidade_id) REFERENCES modalidades (id) ON DELETE CASCADE
    ) ENGINE=InnoDB`);
  await db.query(`
    CREATE TABLE IF NOT EXISTS campo_horarios (
      id          INT UNSIGNED     NOT NULL AUTO_INCREMENT,
      campo_id    INT UNSIGNED     NOT NULL,
      dia_semana  TINYINT UNSIGNED NOT NULL,
      abre        TIME             NOT NULL,
      fecha       TIME             NOT NULL,
      PRIMARY KEY (id),
      KEY idx_ch_campo (campo_id, dia_semana),
      CONSTRAINT fk_ch_campo FOREIGN KEY (campo_id) REFERENCES campos (id) ON DELETE CASCADE,
      CONSTRAINT ck_ch_dia CHECK (dia_semana BETWEEN 1 AND 7)
    ) ENGINE=InnoDB`);

  // jogos.campo_id (opcional): o jogo pode ser num campo da lista ou noutro local qualquer.
  const [colunas] = await db.query(
    `SELECT COUNT(*) AS n FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'jogos' AND COLUMN_NAME = 'campo_id'`,
  );
  if (Number(colunas[0].n) === 0) {
    await db.query('ALTER TABLE jogos ADD COLUMN campo_id INT UNSIGNED NULL AFTER local_nome');
    await db.query('ALTER TABLE jogos ADD CONSTRAINT fk_jogos_campo FOREIGN KEY (campo_id) REFERENCES campos (id) ON DELETE SET NULL');
  }

  const [[{ total }]] = await db.query('SELECT COUNT(*) AS total FROM campos');
  if (Number(total) > 0) return;

  const [modalidades] = await db.query('SELECT id, nome FROM modalidades');
  const idDe = Object.fromEntries(modalidades.map((m) => [m.nome, m.id]));
  for (const [nome, morada, localidade, lat, lng, tipo, piso, preco, tel, aval, desc, mods, horario] of CAMPOS_EXEMPLO) {
    const [r] = await db.query(
      `INSERT INTO campos (nome, morada, localidade, latitude, longitude, tipo, piso, preco_hora, telefone, avaliacao, descricao)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [nome, morada, localidade, lat, lng, tipo, piso, preco, tel, aval, desc],
    );
    for (const m of mods) if (idDe[m]) await db.query('INSERT INTO campo_modalidades VALUES (?, ?)', [r.insertId, idDe[m]]);
    for (const [dias, [abre, fecha]] of Object.entries(horario)) {
      for (const d of diasDe(dias)) {
        // "00:00" a fechar = meia-noite → guarda 23:59 para a comparação funcionar
        await db.query('INSERT INTO campo_horarios (campo_id, dia_semana, abre, fecha) VALUES (?, ?, ?, ?)',
          [r.insertId, d, abre, fecha === '00:00' ? '23:59' : fecha]);
      }
    }
  }
  // Liga os jogos que já existiam ao campo com o mesmo nome.
  await db.query('UPDATE jogos j JOIN campos c ON c.nome = j.local_nome SET j.campo_id = c.id WHERE j.campo_id IS NULL');
}

module.exports = { router, garantirTabelasCampos, abertoEm };
