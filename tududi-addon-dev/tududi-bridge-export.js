'use strict';
// Add-on helper, runs inside the 1.x bridge (/opt/tududi-1x/backend: the
// backend of tududi v1.15.1 on the 2.x node_modules plus sqlite3).
// Exports a tududi 1.x SQLite database for the move to PostgreSQL:
//   <out.json.gz>  full instance export, made as the first admin so it
//                  holds every account (same format as Backup & Restore)
//   <admin.json>   that admin's own account record (uid, email, password
//                  hash), which the export leaves out; the 2.x side creates
//                  the admin from it so the admin keeps their password.
// Usage: DB_FILE=<copy> node scripts/tududi-bridge-export.js <out.json.gz> <admin.json>
// Exit codes: 0 written, 3 no users (nothing to migrate), 1 error.
const fs = require('fs');
const zlib = require('zlib');
const { exportUserData } = require('../services/userDataTransfer');
const { User, Role, sequelize } = require('../models');

(async () => {
    const [out, adminOut] = process.argv.slice(2);
    if (!out || !adminOut) {
        throw new Error('usage: tududi-bridge-export.js <out.json.gz> <admin.json>');
    }

    const role = await Role.findOne({
        where: { is_admin: true },
        order: [['id', 'ASC']],
    });
    const admin = role
        ? await User.findByPk(role.user_id)
        : await User.findOne({ order: [['id', 'ASC']] });
    if (!admin) {
        console.log('No users in the 1.x database, nothing to migrate');
        await sequelize.close();
        process.exit(3);
    }

    const data = await exportUserData(admin.id);
    fs.writeFileSync(out, zlib.gzipSync(JSON.stringify(data)));
    fs.writeFileSync(
        adminOut,
        JSON.stringify({
            uid: admin.uid,
            email: admin.email,
            name: admin.name,
            surname: admin.surname,
            password_digest: admin.password_digest,
            email_verified: admin.email_verified,
        }),
        { mode: 0o600 }
    );
    console.log(
        JSON.stringify({
            admin_email: admin.email,
            version: data.version,
            other_accounts: ((data.instance && data.instance.accounts) || []).length,
            bytes: fs.statSync(out).size,
        })
    );
    await sequelize.close();
})().catch((e) => {
    console.error(`Export failed: ${e.stack || e.message}`);
    process.exit(1);
});
