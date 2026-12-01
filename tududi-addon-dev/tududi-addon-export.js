'use strict';
// Add-on helper, not part of upstream tududi.
// Writes a full instance export (made as the first admin, so it holds every
// account) for the move to tududi 2.x, which runs on PostgreSQL only and
// imports this file. Usage: node scripts/tududi-addon-export.js <out.json.gz>
// Exit codes: 0 written, 3 no users yet (nothing to export), 1 error.
const fs = require('fs');
const zlib = require('zlib');
const { exportUserData } = require('../services/userDataTransfer');
const { User, Role, sequelize } = require('../models');

(async () => {
    const out = process.argv[2];
    if (!out) throw new Error('usage: tududi-addon-export.js <out.json.gz>');

    const role = await Role.findOne({
        where: { is_admin: true },
        order: [['id', 'ASC']],
    });
    const admin = role
        ? await User.findByPk(role.user_id)
        : await User.findOne({ order: [['id', 'ASC']] });
    if (!admin) {
        console.log('No users yet, nothing to export');
        await sequelize.close();
        process.exit(3);
    }

    const data = await exportUserData(admin.id);
    fs.writeFileSync(out, zlib.gzipSync(JSON.stringify(data)));
    console.log(
        JSON.stringify({
            admin_email: admin.email,
            exported_at: data.exported_at,
            version: data.version,
            accounts: (data.instance && data.instance.accounts || []).length,
            bytes: fs.statSync(out).size,
        })
    );
    await sequelize.close();
})().catch((e) => {
    console.error(`Export failed: ${e.stack || e.message}`);
    process.exit(1);
});
