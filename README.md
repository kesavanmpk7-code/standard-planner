# Standard Planner – Multi-Organization

Production architecture: GitHub Pages + Supabase Auth + Supabase PostgreSQL + RLS.

## Organization model
- Unlimited organizations/companies.
- Each user belongs to one organization.
- Roles: Master, Organization Admin, Manager, Employee.
- Organization Admin manages users and role access inside their own organization.
- Master manages organizations at platform level.
- Company login name is unique and is defined by the organization administrator/master.
- The login screen requires Company Login Name + Email + Password.
- Users cannot access another organization's planner data.

## First-time setup
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql` once. This is a fresh-install/reset script for Standard Planner application tables. Do not run it on a production database containing planner data.
3. Supabase Authentication > Users > Add user. Create the first Master email/password user.
4. Create the first Master Auth user with your Master email and password in Supabase Auth.
5. Copy the Auth user's UUID.
6. Edit `supabase/seed.sql`: replace `YOUR COMPANY NAME`, `your-company`, and `FIRST_USER_UUID`. The Master User ID is `administrator`.
7. Run `supabase/seed.sql`.
7. Put the Supabase Project URL and anon/public key into `js/config.js`.
8. Upload the complete project to the GitHub repository, preserving folders.
9. Enable GitHub Pages from `main` / root.

## Security
Never put the Supabase `service_role` key in GitHub Pages or browser JavaScript. Only the anon/public key belongs in `js/config.js`. Passwords are handled by Supabase Auth.

## Important upgrade note
The included `schema.sql` deliberately removes old Standard Planner tables before recreating them so that old UUID/TEXT definitions cannot remain. Use it only for a new/reset planner database. For a live v2 database with real data, create a separate migration/backfill instead of running this reset script.

## Initial Master credentials
Master User ID: administrator
Master password: Qwerty@3424

For security, the password is not hard-coded into the GitHub frontend. Create the Auth user in Supabase using this password, then assign the `administrator` login ID through `seed.sql`.

## Login
Users sign in with Company Login Name + User ID + Password. The User ID is resolved to the Supabase Auth email only for the selected active organization.
