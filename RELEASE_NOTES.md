## What's new in 1.11.3

**A scan's token goes with your user name.** When you give a token to scan a private Git repository, the scan
dialog now has a **User name**, filled in with your SpecForge user name: a personal access token on Bitbucket Server or
Data Center needs its owner's Bitbucket user name. For a Bitbucket Cloud repository, project or workspace access token,
change it to `x-token-auth` (with sign-in off, an empty user name means `x-token-auth`, as before). The scan's log says
which user name was sent, never the token, and a refused token's **Likely cause** says what to check.

Also in 1.11.2: **Logging detail** (Normal, Detailed, Trace every call), every change audited, and slow calls logged.

**Upgrading**: stop the old SpecForge (`bin/specforge stop`), then copy its `data/` folder into the new bundle (and
any settings you changed into its `conf/specforge.yml`). From 1.10.x, the database is updated (two new migrations in 1.11.0, columns only)
when the new version starts: keep a copy of `data/` until you have checked it. From 1.11.x, nothing in the database changes.
