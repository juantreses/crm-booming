-- ANONYMIZE A COPY OF THE PRODUCTION DB (local/test only, NEVER on production)
--
-- Replaces personal data with fake data. Values are derived from the record id, so:
--   * running it twice gives the same result (idempotent);
--   * the same record always gets the same fake name/email/phone;
--   * relations, ids, statuses, dates, amounts and other business data stay intact.
--
-- Run after db-copy-sanitize.sql (both scripts in bin/ do this for you).
-- Every user (except system/api users) gets the password: dev
--
-- When you add an entity or a field with personal data, add it here too.

SET @anon_text = '[geanonimiseerd]';
-- bcrypt hash of the password "dev"
SET @anon_password = '$2y$10$gnUVbxzTLeWCLUVua1lXgef1/QfKQWBPRcyePIpm.dsGzjKjqNrbC';

-- ---------------------------------------------------------------------------
-- Fake name lists (picked per record with CRC32(id))
-- ---------------------------------------------------------------------------
DROP TEMPORARY TABLE IF EXISTS anon_first_name;
CREATE TEMPORARY TABLE anon_first_name (n INT PRIMARY KEY, name VARCHAR(50));
INSERT INTO anon_first_name VALUES
  (0,'Emma'),(1,'Lucas'),(2,'Olivia'),(3,'Noah'),(4,'Louise'),(5,'Arthur'),(6,'Mila'),(7,'Liam'),
  (8,'Elena'),(9,'Jules'),(10,'Lina'),(11,'Adam'),(12,'Nora'),(13,'Louis'),(14,'Julia'),(15,'Victor'),
  (16,'Marie'),(17,'Finn'),(18,'Anna'),(19,'Mats'),(20,'Sofie'),(21,'Lars'),(22,'Hanne'),(23,'Wout'),
  (24,'Fien'),(25,'Stijn'),(26,'Lotte'),(27,'Bram'),(28,'Eline'),(29,'Tom');

DROP TEMPORARY TABLE IF EXISTS anon_last_name;
CREATE TEMPORARY TABLE anon_last_name (n INT PRIMARY KEY, name VARCHAR(50));
INSERT INTO anon_last_name VALUES
  (0,'Peeters'),(1,'Janssens'),(2,'Maes'),(3,'Jacobs'),(4,'Mertens'),(5,'Willems'),(6,'Claes'),
  (7,'Goossens'),(8,'Wouters'),(9,'De Smet'),(10,'Dubois'),(11,'Lambert'),(12,'Hermans'),(13,'Aerts'),
  (14,'Van Damme'),(15,'Desmet'),(16,'Vermeulen'),(17,'Pauwels'),(18,'Martens'),(19,'Michiels'),
  (20,'Smets'),(21,'Coppens'),(22,'Verstraete'),(23,'Hendrickx'),(24,'Leclercq'),(25,'Stevens'),
  (26,'Segers'),(27,'Verhoeven'),(28,'Bogaert'),(29,'Van Dyck');

-- ---------------------------------------------------------------------------
-- People: contacts, leads, targets, users
-- ---------------------------------------------------------------------------
UPDATE contact c
  JOIN anon_first_name f ON f.n = CRC32(CONCAT(c.id, 'f')) % 30
  JOIN anon_last_name l ON l.n = CRC32(CONCAT(c.id, 'l')) % 30
SET
  c.first_name = f.name,
  c.middle_name = NULL,
  c.last_name = CONCAT(l.name, ' ', UPPER(LEFT(MD5(c.id), 4))),
  c.description = IF(NULLIF(c.description, '') IS NULL, c.description, @anon_text),
  c.address_street = IF(NULLIF(c.address_street, '') IS NULL, c.address_street,
    CONCAT('Teststraat ', 1 + CRC32(c.id) % 200)),
  c.c_date_of_birth = IF(c.c_date_of_birth IS NULL, NULL,
    MAKEDATE(YEAR(c.c_date_of_birth), 1) + INTERVAL CRC32(c.id) % 365 DAY),
  c.c_vanko_c_r_m = NULL;

UPDATE lead d
  JOIN anon_first_name f ON f.n = CRC32(CONCAT(d.id, 'f')) % 30
  JOIN anon_last_name l ON l.n = CRC32(CONCAT(d.id, 'l')) % 30
SET
  d.first_name = f.name,
  d.middle_name = NULL,
  d.last_name = CONCAT(l.name, ' ', UPPER(LEFT(MD5(d.id), 4))),
  d.title = NULL,
  d.website = NULL,
  d.account_name = IF(NULLIF(d.account_name, '') IS NULL, d.account_name,
    CONCAT('Bedrijf ', UPPER(LEFT(MD5(d.id), 6)))),
  d.description = IF(NULLIF(d.description, '') IS NULL, d.description, @anon_text),
  d.address_street = IF(NULLIF(d.address_street, '') IS NULL, d.address_street,
    CONCAT('Teststraat ', 1 + CRC32(d.id) % 200)),
  d.c_date_of_birth = IF(d.c_date_of_birth IS NULL, NULL,
    MAKEDATE(YEAR(d.c_date_of_birth), 1) + INTERVAL CRC32(d.id) % 365 DAY),
  d.c_vanko_c_r_m = NULL,
  d.c_notes = IF(NULLIF(d.c_notes, '') IS NULL, d.c_notes, @anon_text),
  d.c_survey_data = IF(NULLIF(d.c_survey_data, '') IS NULL, d.c_survey_data, @anon_text),
  d.c_referred_by = IF(NULLIF(d.c_referred_by, '') IS NULL, d.c_referred_by,
    CONCAT('Doorverwezen ', UPPER(LEFT(MD5(d.id), 4)))),
  d.c_source_url = NULL;

UPDATE target t
  JOIN anon_first_name f ON f.n = CRC32(CONCAT(t.id, 'f')) % 30
  JOIN anon_last_name l ON l.n = CRC32(CONCAT(t.id, 'l')) % 30
SET
  t.first_name = f.name,
  t.middle_name = NULL,
  t.last_name = CONCAT(l.name, ' ', UPPER(LEFT(MD5(t.id), 4))),
  t.title = NULL,
  t.website = NULL,
  t.account_name = NULL,
  t.description = NULL,
  t.address_street = NULL;

-- Users: system/api users are left alone and "admin" keeps its user name. Everyone else
-- gets the user name coach_<hash>; look it up in the user list to log in as that user.
UPDATE user u
  JOIN anon_first_name f ON f.n = CRC32(CONCAT(u.id, 'f')) % 30
  JOIN anon_last_name l ON l.n = CRC32(CONCAT(u.id, 'l')) % 30
SET
  u.first_name = f.name,
  u.middle_name = NULL,
  u.last_name = CONCAT(l.name, ' ', UPPER(LEFT(MD5(u.id), 4))),
  u.user_name = IF(u.user_name = 'admin', u.user_name, CONCAT('coach_', LEFT(MD5(u.id), 8))),
  u.c_slug = IF(NULLIF(u.c_slug, '') IS NULL, u.c_slug, CONCAT('coach-', LEFT(MD5(u.id), 8))),
  u.c_telegram_username = IF(NULLIF(u.c_telegram_username, '') IS NULL, u.c_telegram_username,
    CONCAT('@coach_', LEFT(MD5(u.id), 8))),
  u.c_herbalife_i_d = IF(NULLIF(u.c_herbalife_i_d, '') IS NULL, u.c_herbalife_i_d,
    CONCAT('HL', UPPER(LEFT(MD5(u.id), 8)))),
  u.c_vanko_c_r_m = NULL
WHERE u.type NOT IN ('system', 'api');

UPDATE user SET password = @anon_password WHERE type NOT IN ('system', 'api');
UPDATE user SET api_key = NULL;

-- 2FA secrets (also lets you log in without the 2FA of the real user)
UPDATE user_data
SET auth2_f_a = 0, auth2_f_a_method = NULL, auth2_f_a_totp_secret = NULL, auth2_f_a_email_address = NULL;

-- Preferences can hold an email signature with name/phone/address
UPDATE preferences
SET data = JSON_REMOVE(data, '$.signature')
WHERE JSON_VALID(data) AND JSON_EXISTS(data, '$.signature');

-- ---------------------------------------------------------------------------
-- Email addresses and phone numbers (shared by all entities)
-- ---------------------------------------------------------------------------
-- .invalid is a reserved TLD: these addresses can never receive mail.
UPDATE email_address
SET
  name = CONCAT('anon-', LEFT(MD5(id), 12), '@example.invalid'),
  `lower` = CONCAT('anon-', LEFT(MD5(id), 12), '@example.invalid');

UPDATE phone_number
SET
  name = CONCAT('+324', LPAD(CRC32(id) % 100000000, 8, '0')),
  `numeric` = CONCAT('324', LPAD(CRC32(id) % 100000000, 8, '0'));

-- ---------------------------------------------------------------------------
-- Companies
-- ---------------------------------------------------------------------------
UPDATE account
SET
  name = CONCAT('Bedrijf ', UPPER(LEFT(MD5(id), 6))),
  website = NULL,
  sic_code = NULL,
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text),
  billing_address_street = IF(NULLIF(billing_address_street, '') IS NULL, billing_address_street,
    CONCAT('Teststraat ', 1 + CRC32(id) % 200)),
  shipping_address_street = IF(NULLIF(shipping_address_street, '') IS NULL, shipping_address_street,
    CONCAT('Teststraat ', 1 + CRC32(CONCAT(id, 's')) % 200));

-- ---------------------------------------------------------------------------
-- Free text on activities and custom entities (names often contain the person's name)
-- ---------------------------------------------------------------------------
UPDATE meeting
SET
  name = CONCAT('Afspraak ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text),
  join_url = NULL,
  c_mail_error = IF(NULLIF(c_mail_error, '') IS NULL, c_mail_error, @anon_text);

UPDATE `call`
SET
  name = CONCAT('Gesprek ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE task
SET
  name = CONCAT('Taak ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE `case`
SET
  name = CONCAT('Case ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE opportunity
SET
  name = CONCAT('Opportunity ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE document
SET
  name = CONCAT('Document ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE c_note
SET
  name = CONCAT('Notitie ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text),
  note = IF(NULLIF(note, '') IS NULL, note, @anon_text);

UPDATE c_lead_event
SET
  name = CONCAT('Event ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE c_order
SET
  name = CONCAT('Bestelling ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE c_bodyscan
SET
  name = CONCAT('Bodyscan ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

UPDATE c_body_measurement
SET
  name = CONCAT('Meting ', UPPER(LEFT(MD5(id), 6))),
  description = IF(NULLIF(description, '') IS NULL, description, @anon_text);

-- Herbalife IDs of the teams/coaches
UPDATE c_team
SET herbalife_i_d = CONCAT('HL', UPPER(LEFT(MD5(id), 8)))
WHERE NULLIF(herbalife_i_d, '') IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Emails
-- ---------------------------------------------------------------------------
UPDATE email
SET
  name = CONCAT('E-mail ', UPPER(LEFT(MD5(id), 6))),
  body = IF(NULLIF(body, '') IS NULL, body, CONCAT('<p>', @anon_text, '</p>')),
  body_plain = IF(NULLIF(body_plain, '') IS NULL, body_plain, @anon_text),
  from_string = NULL,
  reply_to_string = NULL,
  address_name_map = NULL,
  ics_contents = NULL;

UPDATE sms SET body = @anon_text, from_name = NULL;

-- ---------------------------------------------------------------------------
-- Stream: keep only posts (text replaced). The other note types store copies of
-- names, emails and old/new field values in their data.
-- ---------------------------------------------------------------------------
DELETE FROM note WHERE type IS NULL OR type <> 'Post';
UPDATE note SET post = IF(NULLIF(post, '') IS NULL, post, @anon_text), data = '{}';
DELETE nu FROM note_user nu LEFT JOIN note n ON n.id = nu.note_id WHERE n.id IS NULL;
DELETE nt FROM note_team nt LEFT JOIN note n ON n.id = nt.note_id WHERE n.id IS NULL;
DELETE np FROM note_portal np LEFT JOIN note n ON n.id = np.note_id WHERE n.id IS NULL;

-- ---------------------------------------------------------------------------
-- Attachments: the files themselves are not in the dump, only their names
-- ---------------------------------------------------------------------------
UPDATE attachment
SET name = CONCAT('bestand-', LEFT(MD5(id), 8),
  IF(name LIKE '%.%', CONCAT('.', SUBSTRING_INDEX(name, '.', -1)), ''));

-- ---------------------------------------------------------------------------
-- Credentials and tokens
-- ---------------------------------------------------------------------------
UPDATE email_account SET password = NULL, smtp_password = NULL, username = NULL, smtp_username = NULL;
UPDATE inbound_email SET password = NULL, smtp_password = NULL, username = NULL, smtp_username = NULL;
UPDATE webhook SET is_active = 0, secret_key = NULL;
UPDATE google_contacts_pair
SET google_account_email = CONCAT('anon-', LEFT(MD5(id), 12), '@example.invalid');
UPDATE google_calendar_user SET sync_token = NULL, page_token = NULL;
UPDATE google_calendar_recurrent_event SET page_token = NULL;

TRUNCATE TABLE auth_token;
TRUNCATE TABLE app_secret;
TRUNCATE TABLE password_change_request;
TRUNCATE TABLE two_factor_code;
TRUNCATE TABLE unique_id;
TRUNCATE TABLE o_auth_account;
TRUNCATE TABLE o_auth_access_token;
TRUNCATE TABLE o_auth_refresh_token;
TRUNCATE TABLE o_auth_authorization_code;

-- ---------------------------------------------------------------------------
-- Logs and queues (IP addresses, user names, copies of data)
-- ---------------------------------------------------------------------------
TRUNCATE TABLE auth_log_record;
TRUNCATE TABLE action_history_record;
TRUNCATE TABLE app_log_record;
TRUNCATE TABLE notification;
TRUNCATE TABLE import_error;
TRUNCATE TABLE lead_capture_log_record;
TRUNCATE TABLE campaign_log_record;
TRUNCATE TABLE email_queue_item;
TRUNCATE TABLE webhook_queue_item;
TRUNCATE TABLE webhook_event_queue_item;
TRUNCATE TABLE job;

DROP TEMPORARY TABLE IF EXISTS anon_first_name;
DROP TEMPORARY TABLE IF EXISTS anon_last_name;
