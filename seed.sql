-- ============================================================
-- FIRST MASTER + FIRST ORGANIZATION SETUP
-- Run this only AFTER schema.sql succeeds and AFTER creating the
-- first user in Supabase Authentication > Users.
-- ============================================================

-- Replace the values in this block before running.
insert into public.organizations(name, login_name, default_user_organization_name, active)
values(
  'YOUR COMPANY NAME',
  'your-company',
  'YOUR COMPANY NAME',
  true
)
on conflict(login_name) do update
set name = excluded.name,
    default_user_organization_name = excluded.default_user_organization_name,
    active = true;

-- Replace FIRST_USER_UUID with the UUID shown for the first Auth user.
-- Create the Auth user first with your chosen email and password.
-- Master login ID in the planner is: administrator
-- UUID cast is explicit to prevent uuid/text comparison errors.
update public.profiles
set organization_id = (select id from public.organizations where login_name = 'your-company'),
    role = 'master',
    full_name = 'Standard Planner Master',
    login_id = 'administrator',
    active = true
where id = 'FIRST_USER_UUID'::uuid;

-- Verify the setup.
select p.id, p.full_name, p.email, p.role,
       o.name as organization_name,
       o.login_name as organization_login_name
from public.profiles p
left join public.organizations o on o.id = p.organization_id
where p.role = 'master';
