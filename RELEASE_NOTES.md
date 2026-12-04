## What's new in 1.2.0

- **Database design**: tables, columns, keys, links between tables, indexes and views. **Create from objects**
  drafts the tables from the objects your Persist rules save. You also get an ER diagram, and DDL for
  PostgreSQL, Oracle, MySQL and MariaDB. The generated code uses the designed tables and gets a Flyway migration.
- **Flows**: one sequence diagram across several APIs, such as the SGQR QR payment journey. Start one from a
  capability; the messages one API publishes are linked to the API that receives them.
- **Versions**: every capability, endpoint, object, field, error code, table and view has a version number,
  with its history and what changed in each version.
- **Capabilities**: Channel, Segment and Entity on every level (L1 to L8), picked from lists admins keep.
- **Endpoints**: Application and Repository drop-downs, picked from lists admins keep.
- **Generated value classes**: a class-name suffix (e.g. `OrderVO`), their package, and classes or Java records.
- **Sign-in**: SpecForge accounts, your company directory (LDAP / Active Directory) or Bitbucket. On first
  start SpecForge makes the account `admin` and writes its password to `data/initial-admin-password.txt`. You
  choose your own password at first sign-in.
- **Roles and permissions**: Viewer, SA Maker, SA Checker and Admin, and a role × feature matrix admins edit
  under **Administration**, with an audit log.
- **Four-eyes approval**: live projects change only through changes a checker approves, shown item by item.
  A new project, or deleting one, needs approval too.

**Upgrading from 1.1**: stop the old SpecForge (`bin/specforge stop`), then copy its `data/` folder into the new
bundle (and any settings you changed into its `conf/specforge.yml`). Your projects carry over; the first start
adds the new tables and makes the `admin` account. Sign-in is on from then on: add people under
**Administration**, including at least one checker, since nobody can approve their own change.
