## What's new in 1.2.1

- **Application and repository when creating an endpoint**: the **New endpoint** dialog has both drop-downs.
- **Repositories belong to applications**: under **Administration → Applications and repositories**, each
  repository can be given its application. On an endpoint:
  - choosing an application offers its repositories, plus those of no application;
  - choosing a repository sets its application;
  - a repository of another application is refused.

  Renaming an application keeps its repositories with it. An application that still has repositories can't be
  deleted.

For everything new in 1.2 (database design, flows, versions, Channel/Segment/Entity, and more), see the
[1.2.0 release](../v1.2.0).

**Upgrading from 1.1**: stop the old SpecForge (`bin/specforge stop`), then copy its `data/` folder into the new
bundle (and any settings you changed into its `conf/specforge.yml`). The first start makes the `admin` account and
writes its password to `data/initial-admin-password.txt`; from then on everyone signs in. From 1.2.0, copying
`data/` is all it takes.
