'use strict';
// Add-on helper, runs in tududi 2.x (/app/backend) against the empty
// PostgreSQL database during the one-time move from SQLite.
// 1. Creates the 1.x admin from <admin.json> (same uid, email and password
//    hash) unless an account with that uid or email already exists, and
//    makes sure it is an admin.
// 2. Imports <export.json.gz> as that admin (the same import as
//    Backup & Restore > Import from File, with merge), which also recreates
//    every other account with its own password hash.
// Prints one JSON line: { admin_email, stats }.
// Usage: node scripts/tududi-addon-import.js <export.json.gz> <admin.json>
const fs = require('fs');
const path = require('path');
const { User, Role, sequelize } = require('../models');
const backupService = require('../modules/backup/service');

(async () => {
    const [exportFile, adminFile] = process.argv.slice(2);
    if (!exportFile || !adminFile) {
        throw new Error('usage: tududi-addon-import.js <export.json.gz> <admin.json>');
    }
    const a = JSON.parse(fs.readFileSync(adminFile, 'utf8'));

    let admin = await User.findOne({ where: { uid: a.uid } });
    if (!admin && a.email) {
        admin = await User.findOne({
            where: { email: a.email.trim().toLowerCase() },
        });
    }
    if (!admin) {
        // password_digest is set directly so the 1.x hash is kept as is
        admin = await User.create({
            uid: a.uid,
            email: a.email || null,
            name: a.name,
            surname: a.surname,
            password_digest: a.password_digest || null,
            email_verified: a.email_verified !== false,
        });
    }
    const [role] = await Role.findOrCreate({
        where: { user_id: admin.id },
        defaults: { user_id: admin.id, is_admin: true },
    });
    if (!role.is_admin) await role.update({ is_admin: true });

    const result = await backupService.importData(
        admin.id,
        {
            buffer: fs.readFileSync(exportFile),
            originalname: path.basename(exportFile),
        },
        { merge: 'true' }
    );
    console.log(JSON.stringify({ admin_email: admin.email, stats: result.stats }));
    await sequelize.close();
})().catch((e) => {
    console.error(`Import failed: ${e.stack || e.message}`);
    if (e.errors) console.error(JSON.stringify(e.errors));
    process.exit(1);
});
