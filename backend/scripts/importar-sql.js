// =============================================================
// Envia ficheiros .sql para a base de dados configurada no .env
// (XAMPP ou Azure Database for MySQL — usa as mesmas variáveis DB_*).
//
// Uso (dentro da pasta backend):
//   npm run db:testar                                  → só testa a ligação
//   npm run db:importar -- ../database/schema.sql ../database/seed.sql
//   npm run db:importar -- C:/Users/eu/Downloads/whoplay.sql
//
// Antes de correr cada ficheiro, cria a base de dados DB_NAME (se ainda
// não existir) e seleciona-a, por isso também funciona com exportações
// do phpMyAdmin que não trazem "CREATE DATABASE".
// =============================================================
const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');
const config = require('../src/config');

async function main() {
  const ficheiros = process.argv.slice(2);
  const { database, ...semBd } = config.db;

  console.log(`→ A ligar a ${semBd.host}:${semBd.port} como ${semBd.user}${semBd.ssl ? ' (TLS)' : ''}…`);
  const ligacao = await mysql.createConnection({
    ...semBd,
    charset: 'utf8mb4',
    multipleStatements: true, // um ficheiro .sql tem muitas instruções
  });

  const [[{ versao }]] = await ligacao.query('SELECT VERSION() AS versao');
  console.log(`✓ Ligado (servidor ${versao}).`);

  if (ficheiros.length === 0) {
    const [bds] = await ligacao.query('SHOW DATABASES');
    console.log('Bases de dados:', bds.map((b) => b.Database).join(', '));
    await ligacao.end();
    return;
  }

  for (const ficheiro of ficheiros) {
    const caminho = path.resolve(ficheiro);
    const sql = fs.readFileSync(caminho, 'utf8');

    await ligacao.query(
      `CREATE DATABASE IF NOT EXISTS \`${database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`,
    );
    await ligacao.query(`USE \`${database}\``);

    console.log(`→ A executar ${path.basename(caminho)}…`);
    await ligacao.query(sql);
    console.log(`✓ ${path.basename(caminho)} importado.`);
  }

  const [tabelas] = await ligacao.query(
    'SELECT table_name AS t, table_rows AS n FROM information_schema.tables WHERE table_schema = ? ORDER BY t',
    [database],
  );
  console.log(`\nTabelas em ${database}:`);
  for (const { t, n } of tabelas) console.log(`  ${t} (~${n} linhas)`);

  await ligacao.end();
}

main().catch((erro) => {
  console.error(`✗ ${erro.code ?? 'ERRO'}: ${erro.message}`);
  if (erro.code === 'ECONNREFUSED' || erro.code === 'ETIMEDOUT') {
    console.error('  Verifica DB_HOST/DB_PORT e, na Azure, a regra de firewall com o teu IP.');
  }
  if (erro.code === 'ER_ACCESS_DENIED_ERROR') {
    console.error('  Utilizador ou palavra-passe errados (DB_USER / DB_PASSWORD).');
  }
  if (/secure transport|SSL/i.test(erro.message)) {
    console.error('  A Azure exige TLS: põe DB_SSL=true no .env.');
  }
  process.exit(1);
});
