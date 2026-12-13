// Lê o ficheiro .env e junta todas as configurações num só sítio.
require('dotenv').config({ quiet: true });
const fs = require('node:fs');

function lerSsl() {
  if (String(process.env.DB_SSL).toLowerCase() !== 'true') return undefined;
  const ssl = { rejectUnauthorized: true };
  if (process.env.DB_SSL_CA) ssl.ca = fs.readFileSync(process.env.DB_SSL_CA, 'utf8');
  return ssl;
}

module.exports = {
  port: Number(process.env.PORT) || 3000,
  db: {
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'whoplay',
    // A Azure Database for MySQL só aceita ligações cifradas (TLS).
    // DB_SSL=true liga o TLS; o certificado da Azure (DigiCert) já vem no Node.
    // Se precisares de outro certificado, indica o ficheiro em DB_SSL_CA.
    ssl: lerSsl(),
  },
  jwtSecret: process.env.JWT_SECRET || 'so-para-desenvolvimento',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
};
