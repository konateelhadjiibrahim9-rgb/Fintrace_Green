const fs = require('fs');
const path = require('path');

const read = (relativePath) => fs.readFileSync(
  path.join(__dirname, '..', relativePath),
  'utf8',
);

describe('admin privilege route contract', () => {
  test('user role and subscription changes pass through the superadmin gate', () => {
    const routes = read('src/routes/users.routes.js');
    const service = read('src/services/user.service.js');

    expect(routes).toContain('requireSuperAdminForUserPrivileges');
    expect(routes).toContain("router.put('/:id', requireSuperAdminForUserPrivileges, usersController.update)");
    expect(service).toContain("'role', 'subscription'");
    expect(service).toContain("'SUPERADMIN_REQUIRED'");
  });

  test('administrative Premium grants require superadmin authorization', () => {
    const routes = read('src/routes/subscriptions.routes.js');
    expect(routes).toContain("router.post('/grant/:userId', requireSuperAdmin, subscriptionsController.grantPremium)");
    expect(routes).toMatch(
      /const \{[\s\S]*?\brequireSuperAdmin\b[\s\S]*?\} = require\('\.\.\/middleware\/auth'\);/,
    );
  });
});
