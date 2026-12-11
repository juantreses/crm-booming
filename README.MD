# Local Development Setup

This guide will walk you ghtough setting up a local dev env for this project using Docker.

## Prerequisites

You need to have [Docker Desktop](https://docs.docker.com/desktop/setup/install/linux/) installed on your machine. This includes Docker and Docker Compose, which are essential for running the local environment.

***

### 1. Initial Setup

First, create a project directory and a `docker-compose.yml` file to define your services.

1. Create a new directory for your project:

```bash
mkdir crm-sfc
cd crm-sfc
```

2. Create a `docker-compose.yml` file and add the following content. This configuration sets up a MariaDB database and the EspoCRM application server, linking them together on a virtual network.

```yaml
services:
  espocrm-db:
    container_name: espocrm-db
    image: mariadb:10.6
    restart: always
    ports:
      - "3306:3306"
    environment:
      - MARIADB_ROOT_PASSWORD=your_root_password
      - MARIADB_DATABASE=espocrm_db
      - MARIADB_USER=espocrm_user
      - MARIADB_PASSWORD=your_db_password
    volumes:
      - espocrm-db:/var/lib/mysql

  espocrm:
    container_name: espocrm
    image: espocrm/espocrm:latest
    restart: always
    depends_on:
      - espocrm-db
    ports:
      - "8080:80"
    volumes:
      - ./app:/var/www/html
    environment:
      - ESPOCRM_DATABASE_HOST=espocrm-db
      - ESPOCRM_DATABASE_USER=espocrm_user
      - ESPOCRM_DATABASE_PASSWORD=your_db_password
      - ESPOCRM_DATABASE_NAME=espocrm_db
      - ESPOCRM_SITE_URL=http://localhost:8080
      - ESPOCRM_ADMIN_USERNAME=admin
      - ESPOCRM_ADMIN_PASSWORD=admin

volumes:
  espocrm-db:
```

3. Start the Docker containers:

```bash
docker compose up -d
```

4. Fix permissions

Change ownership of the newly create `app` folder.
```bash
sudo chown -R www-data:www-data app/;
sudo chmod -R g+w app/;
sudo chmod -R g+s app/;
```

If your user is not part of the www-data user group yet, let us fix that right now.
```bash
sudo usermod -a -G www-data $user

#Either log out and back in or do a temporary group switch for the current shell
newgrp www-data
```

***

### 2. Get the Application & Database

Your `crm-sfc` directory now contains a Docker setup, but you would start a fresh install when you would hoist your containers. You need to pull the application files from the Git repository and restore the production database.

1. Pull the application code.

    The `docker-compose.yml` file mounts a local `app` directory to the container. You need to clone the Git repository into this folder.

```bash
cd app
git init
git remote add origin [this_gitlab_repo_url]
git pull origin master
cd ..
```

2. Backup the production DB (sanitized dump).

    Create a sanitized database dump file. The sanitizer and anonymizer SQL are appended to the dump so they run on import.
    Until it is imported, the file still holds real personal data: import it right away and delete it afterwards.

```bash
CONFIRM=1 DB_HOST=your_prod_host DB_USER=your_prod_user DB_PASSWORD=your_prod_password DB_NAME=your_prod_db OUT_FILE=db.sanitized.sql app/bin/db-copy-sanitize-dump.sh
```

3. Import the database locally.

    Copy the `db.sql` file to your local `crm-sfc` directory. Then, run the following command to import the database into your local Docker container. The `mysql` client will connect to your Docker container's database service.

```bash
mysql -u espocrm_user -p --host=127.0.0.1 --port=3306 espocrm_db < db.sanitized.sql
```

Use `your_db_password` for the password. Then delete the dump:

```bash
rm db.sanitized.sql
```

4. Sanitize and anonymize the copied database (required).

Run the sanitizer script to prevent live syncs, cronjobs, and outbound mail in local/test, and to anonymize
the personal data. It already ran on import; running it again is harmless and also covers a copy that was made
another way.

```bash
CONFIRM=1 DB_PASSWORD=your_db_password app/bin/db-copy-sanitize.sh
```

If your DB is not local, you must also set `CONFIRM_REMOTE=1`. You can override connection settings with `DB_HOST`, `DB_PORT`, `DB_NAME`, and `DB_USER`.

#### Anonymization

`bin/db-copy-anonymize.sql` replaces personal data with fake data. Fake values are derived from the record id,
so the script is idempotent and relations stay intact. What it does:

- Contacts, leads, targets and users get fake names; streets, notes, survey data, descriptions and external IDs
  are replaced; a date of birth keeps its year but gets another day.
- All email addresses become `anon-<hash>@example.invalid` (a reserved domain that can never receive mail),
  all phone numbers a fake `+324...` number.
- Meetings, calls, tasks, emails, notes, orders, body scans, etc. get a generic name and their free text is replaced.
- The stream only keeps posts (with replaced text); attachments get a generic file name.
- Passwords, API keys, 2FA secrets, mailbox passwords, tokens, logs and queues are cleared. Webhooks are disabled.

Every user (except system/API users) gets the password `dev`. Admins keep their user name, so you log in with
your own admin account and `dev`. Other users are renamed to `coach_<hash>`: look up the user name in
Administration > Users.
Uploaded files (`data/upload`) are not in the dump: don't copy them from production.

When you add an entity or a field that holds personal data, add it to `bin/db-copy-anonymize.sql`.

BELANGRIJK BIJ KOPIE
Volgende queries moeten gerund worden op de test/lokale omgeving na het nemen van een kopie. Anders kan dit issues geven met foute syncs en mails:

```sql
-- 1. Wis alle Google Calendar (en andere externe) tokens van gebruikers
TRUNCATE TABLE external_account;

-- 2. Schakel alle Scheduled Jobs (Cronjobs) uit, zodat er op de achtergrond niets begint te draaien
UPDATE scheduled_job SET status = 'Inactive';

-- 3. Schakel alle Inkomende (Groep) mailboxen uit
UPDATE inbound_email SET status = 'Inactive';

-- 4. Schakel alle Persoonlijke mailboxen (van users) uit
UPDATE email_account SET status = 'Inactive';

-- 5. Wis de Google Integratie API keys op systeemniveau
UPDATE integration SET data = NULL WHERE id = 'Google';
```

***

### 3. Finalizing the Setup

Now that the application files and database are in place, you need to update the configuration to work in the local environment.

1. Add a config-internal file

    Add a `config-internal.php` file similar to what is in production. Replace the DB settings with the DB settings from the `docker-compose.yml` file.

***

## Code quality: Rector, PHPStan, PHP_CodeSniffer & PHPUnit

The QA tools live in `tools/` with their own `composer.json`, separate from Espo's `vendor/`.
An Espo upgrade replaces `vendor/` and `application/`, so the tools are kept out of it.
`tools/vendor/` is git-ignored and never deployed.

The tools only look at our own code in `custom/Espo`. Espo core is never rewritten. `custom/Espo/Modules/Google` is skipped too:
it is the licensed EspoCRM Google Integration extension, and an extension update overwrites it.

Run `bin/qa` from the host (inside `app/`). If a container named `espocrm` is running, the script runs itself
inside that container as `www-data`, so it uses the PHP version Espo runs on.
Use `ESPO_CONTAINER=...` to point it at a different container name.

```bash
bin/qa install      # once: installs Rector, PHPStan, PHPCS + PHPUnit into tools/vendor
bin/qa all          # lint + coding standard + PHPStan + tests + Rector dry-run (run before committing)
bin/qa stan         # PHPStan static analysis
bin/qa stan-all     # PHPStan without baseline: also existing errors, with line numbers
bin/qa test         # PHPUnit tests (tests/)
bin/qa cs-fix       # auto-fix coding standard issues
bin/qa rector       # show what Rector would change (dry-run)
bin/qa rector-fix   # apply Rector changes; review the diff with git afterwards
bin/qa cs custom/Espo/Modules/Booking   # limit to one module
```

Config: `rector.php`, `phpstan.neon.dist` (+ `phpstan-base.neon`), `phpcs.xml.dist` and `phpunit.xml.dist` in the repo root.

### Tests

Unit tests live in `tests/Unit`, mirroring `custom/Espo` (e.g. `tests/Unit/Modules/Links/...`).
They mock Espo classes (`EntityManager`, `Metadata`, `Config`, repositories), so they need no database.
Helpers in `tests/Support/`:

- `EntityStubs`: `Entity` stubs with fixed attribute values (read-only).
- `FakeEntity`: a real in-memory Espo entity, for code that also writes fields (`$lead->set('cStage', ...)`).
  Add an attribute to its list when your code uses a new field, otherwise `set()` silently ignores it.
  `FakeEntity::fetched()` gives an entity as loaded from the database (for hooks that use `isNew()`,
  `getFetched()` or `isAttributeChanged()`), `FakeEntity::typed()` a specific class such as `Email`.
- `InMemoryEntityManager`: an `EntityManager` stub backed by `FakeEntity` records; it records what was saved.
- `RecordingQueries`: repository/query builder stubs for repository code; each query chain is recorded as one
  line (`CCalendar where {...} order name find`) and returns the entities you set per entity type.

`tests/Unit/Modules/LeadManager/Handlers/HandlerTestCase.php` wires a lead outcome handler with recording
collaborators, so a test compares the logged events, notes, follow-ups and meeting changes as plain lists.

Covered so far: `Utils`, `Links`, `LeadManager` (all but the controllers), `Booking`, `Calendar`, `ContactManager`,
and in `Custom`: the enums, `GroupAssignmentService`, `EntitySyncService`, the `COrder` hooks and the `Widget` entry point.
The other `Custom` hooks only call these services; the remaining small modules have hardly any logic.

The tests run with UTC as PHP's default timezone, like Espo (set in `tests/bootstrap.php`).

Before running `bin/qa rector-fix` on a module, first write tests that capture its **current** behaviour,
then run Rector and the tests again. A failing test means Rector changed behaviour:

```bash
bin/qa test
bin/qa rector-fix custom/Espo/Modules/Links
bin/qa test
```

### PHPStan baseline

PHPStan runs at level 5. The errors that already existed when it was added are listed in `phpstan-baseline.neon`
and ignored, so `bin/qa stan` only fails on **new** errors. When you fix an error from the baseline, run
`bin/qa stan-baseline` to remove it from the list. Don't regenerate the baseline just to hide a new error.
The baseline is now empty: every error found when PHPStan was added has been fixed. Keep it that way.

The baseline only stores the message and file, not the line. To see the baselined errors with their line,
run PHPStan without the baseline (settings in `phpstan-base.neon`, `phpstan.neon.dist` adds the baseline):

```bash
bin/qa stan-all Booking
```

### PHP / Espo upgrades

`rector.php` targets the PHP version production runs **today** (`withPhpSets(php83: true)`).
Upgrade path:

1. Upgrade the local container (Espo image / PHP version) and run `bin/qa lint` + test the app.
2. Upgrade production.
3. Only then bump `withPhpSets(...)` to the new version (e.g. `php85: true`), run `bin/qa rector-fix`
   and commit that as a separate commit.

Rector resolves Espo's classes through `vendor/autoload.php`, so it needs the matching Espo `vendor/` to be present.
After an Espo upgrade, `bin/qa stan` is the quickest way to find our code that uses Espo classes or methods that
were removed or changed (`class.notFound`, `method.notFound`, wrong argument types). It only sees what is typed, so
still read the Espo release notes and test the app.

***

## Testing on PHP 8.5 locally

Espo 10.1.4 supports PHP `>=8.3.0 <8.6.0`. The official `espocrm/espocrm` image uses PHP 8.4, so for PHP 8.5
there is an image of our own in `docker/php85/Dockerfile`: Apache + PHP 8.5 with the extensions Espo needs, and
without Espo's install script (the repo is mounted).

In the `docker-compose.yml` next to `app/`, replace the `image:` of the `espocrm` service (keep the rest,
including `container_name: espocrm`, which `bin/qa` uses):

```yaml
  espocrm:
    container_name: espocrm
    build: ./app/docker/php85
    image: crm-booming-php85
    # ... ports, volumes, depends_on as before
```

Then:

```bash
docker compose build espocrm
docker compose up -d espocrm
docker exec espocrm php -v
bin/qa all
docker exec -u www-data espocrm tools/vendor/bin/phpunit --display-deprecations
```

Also check Administration > System Requirements and click through the app (widget booking, calendar, logging a
lead, Google calendar sync, mails). To go back to the official image, restore the `image:` line and run
`docker compose up -d espocrm`.

Only after production runs PHP 8.5: set `withPhpSets(php85: true)` in `rector.php`, run `bin/qa rector-fix`,
`bin/qa test` and `bin/qa cs-fix`, and commit that separately.
