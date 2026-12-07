// Fotografias de perfil: GET /fotos/:id (pública, para as imagens carregarem
// diretamente na app) e as funções usadas por PUT/DELETE /perfil/foto.
const express = require('express');
const db = require('../db');
const { ErroApi } = require('../utils/erros');

const router = express.Router();

// Cria a tabela numa base de dados importada antes de haver fotografias.
async function garantirTabelaFotos() {
  await db.query(`
    CREATE TABLE IF NOT EXISTS fotos_perfil (
      utilizador_id  INT UNSIGNED  NOT NULL,
      tipo           VARCHAR(20)   NOT NULL,
      imagem         MEDIUMBLOB    NOT NULL,
      atualizado_em  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      PRIMARY KEY (utilizador_id),
      CONSTRAINT fk_foto_utilizador FOREIGN KEY (utilizador_id) REFERENCES utilizadores (id) ON DELETE CASCADE
    ) ENGINE=InnoDB`);
}

// Reconhece o formato pelos primeiros bytes (não confia no Content-Type).
function tipoDaImagem(buffer) {
  if (buffer.length > 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) return 'image/jpeg';
  if (buffer.length > 8 && buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) {
    return 'image/png';
  }
  if (buffer.length > 12 && buffer.toString('ascii', 0, 4) === 'RIFF' && buffer.toString('ascii', 8, 12) === 'WEBP') {
    return 'image/webp';
  }
  return null;
}

const MAX_BYTES = 5 * 1024 * 1024;

// Corpo em bruto (os bytes da imagem), até 5 MB.
const lerImagem = express.raw({ type: () => true, limit: MAX_BYTES });

async function guardarFoto(utilizadorId, buffer) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) throw new ErroApi(400, 'Envia uma imagem.');
  const tipo = tipoDaImagem(buffer);
  if (!tipo) throw new ErroApi(400, 'Formato não suportado. Usa JPG, PNG ou WebP.');
  await db.query(
    `INSERT INTO fotos_perfil (utilizador_id, tipo, imagem) VALUES (?, ?, ?)
     ON DUPLICATE KEY UPDATE tipo = VALUES(tipo), imagem = VALUES(imagem), atualizado_em = CURRENT_TIMESTAMP`,
    [utilizadorId, tipo, buffer],
  );
  return versaoDaFoto(utilizadorId);
}

async function apagarFoto(utilizadorId) {
  await db.query('DELETE FROM fotos_perfil WHERE utilizador_id = ?', [utilizadorId]);
}

async function versaoDaFoto(utilizadorId) {
  const [linhas] = await db.query(
    'SELECT UNIX_TIMESTAMP(atualizado_em) AS v FROM fotos_perfil WHERE utilizador_id = ?',
    [utilizadorId],
  );
  return linhas.length ? Number(linhas[0].v) : null;
}

// GET /fotos/12  → bytes da imagem
router.get('/:id', async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(404, 'Foto não encontrada.');
  const [linhas] = await db.query('SELECT tipo, imagem FROM fotos_perfil WHERE utilizador_id = ?', [id]);
  if (linhas.length === 0) throw new ErroApi(404, 'Foto não encontrada.');
  res.set({
    'Content-Type': linhas[0].tipo,
    'X-Content-Type-Options': 'nosniff',
    // O endereço muda a cada nova foto (?v=…), por isso pode ficar em cache.
    'Cache-Control': 'public, max-age=86400',
  });
  res.send(linhas[0].imagem);
});

module.exports = { router, garantirTabelaFotos, lerImagem, guardarFoto, apagarFoto };
