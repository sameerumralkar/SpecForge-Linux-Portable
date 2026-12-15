SpecForge, portable, for Linux
==============================

Everything SpecForge needs is in this folder: nothing to install, and no internet needed, on any 64-bit Linux
with glibc 2.28 or newer (Ubuntu 20.04+, Debian 10+, RHEL/Rocky/Alma 8+, Amazon Linux 2023, SUSE 15+).
Use the x64 folder on Intel/AMD and the arm64 one on ARM (`uname -m` says x86_64 or aarch64).

  app/specforge.jar   SpecForge
  runtime/jdk         Java 21 (full JDK)
  runtime/node        Node.js and npm
  runtime/maven       Maven, set up to work offline
  runtime/fonts, lib  fonts, and the font libraries for drawing diagrams
  repository/         every Maven library: for rebuilding SpecForge, its tests, and building generated projects
  source/             SpecForge's source, with its npm modules (frontend/node_modules) installed
  conf/               settings
  data/               your projects (the database)
  logs/               the log


Where the UI is
---------------
There is no frontend/dist folder to deploy: the UI is already built and packed inside app/specforge.jar
(BOOT-INF/classes/static), and the jar serves it together with the API on port 8080. No Node.js or web server is
needed to run SpecForge. To see it is there:

  runtime/jdk/bin/jar tf app/specforge.jar | grep static/index.html

source/frontend/dist only appears while bin/specforge-build rebuilds the UI, which packs it into a new
app/specforge.jar. The dist folders under source/frontend/node_modules belong to the npm packages (React, MUI,
Vite...): they are used for rebuilding, not served.


Install
-------
Copy the .tar.gz to the box, then:

  tar -xzf specforge-*-linux-*.tar.gz        # makes the folder specforge/ (anywhere: /opt, your home, ...)
  cd specforge
  bin/specforge start

It prints the addresses to open, e.g. http://<this box>:8080. The first start adds the Order Service sample.


Every day
---------
  bin/specforge start | stop | restart | status
  bin/specforge logs        follow the log (Ctrl+C to stop following)
  bin/specforge run         run in the foreground
  bin/specforge version     versions of SpecForge, Java, Node.js, npm and Maven


Settings: conf/specforge.yml
----------------------------
  server.address   0.0.0.0 = other computers can connect (the default); 127.0.0.1 = this box only
  server.port      8080
  specforge.data-dir   where the projects are kept (data/ in this folder)
  specforge.auth       sign-in: SpecForge accounts, Bitbucket; four-eyes approval
  PostgreSQL, Oracle   instead of the built-in database: see the commented lines
Restart after a change: bin/specforge restart.

Signing in
----------
On first start SpecForge makes the account "admin" and writes its password to data/initial-admin-password.txt
(also in bin/specforge logs). Sign in with it, choose your own password, then add people (and their roles) under
Administration. To let people sign in with Bitbucket instead, fill in the commented lines under specforge.auth
in conf/specforge.yml. Live projects change only through changes a checker approves.

Keep the port to the people who need it all the same. If the box has a firewall:
  firewalld (RHEL, Rocky, Alma):  sudo firewall-cmd --permanent --add-port=8080/tcp && sudo firewall-cmd --reload
  ufw (Ubuntu):                   sudo ufw allow 8080/tcp


Start with the box (systemd)
----------------------------
  sudo install/install-service.sh
Runs SpecForge as the user "specforge", from this folder, at boot, restarting it if it stops. Then use
  systemctl status|restart|stop specforge;  journalctl -u specforge -f


Back up and move
----------------
Your projects are in data/ (stop SpecForge first, then copy it). The whole folder can be moved or copied to
another box of the same CPU type: it keeps working. Projects can also be exported as JSON: a project's
Overview & settings > Export project (JSON); import with New project > Import from files.


Rebuild SpecForge, or work on it, offline
-----------------------------------------
  bin/specforge-build            rebuilds app/specforge.jar from source/ (UI with Node.js/npm, server with Maven)
  bin/specforge-build --test     the same, running every test first
  bin/specforge restart          to use the new build

To use the bundled tools by hand:
  source bin/env.sh              puts this folder's java, node, npm and mvn first on the PATH
  cd source/frontend && npm run dev      the UI in development mode (with the server running), on port 5173
  cd source/backend && mvn -o test       the server's tests

Maven works offline from repository/, which holds everything SpecForge and the projects it generates need.
To let it download something new, set <offline>false</offline> in runtime/maven/conf/settings.xml (needs the
internet). npm likewise: source/frontend/node_modules is complete; "npm install" of new packages needs the
internet.

Projects SpecForge generates (Generated code > download) build offline too:
  source bin/env.sh; cd <unzipped project>; mvn package


Problems
--------
  "Permission denied"         run from a folder you own, or as the user that unpacked it
  "Address already in use"    something else uses 8080: change server.port in conf/specforge.yml
  Can't connect from another computer: is server.address 0.0.0.0, and is the port open in the firewall?
  Anything else: logs/specforge.log (also under Administration -> Logs in SpecForge); if it won't start: logs/console.log

The software in runtime/ is redistributed under its own licences: see THIRD-PARTY.txt.
