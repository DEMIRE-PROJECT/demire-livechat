# DEMIRE LIVECHAT v1 — setup package

## What is included
- `public/index.html`: admin login and inbox dashboard, connected to Supabase Auth, Postgres and Realtime.
- `public/widget.html`: visitor chat page; creates an anonymous visitor session and a conversation.
- `public/config.js`: public Supabase project URL, publishable/anon key and team UUID.
- `supabase/schema.sql`: initial schema and row-level access policies.

## Important before launch
This is a deployable first implementation, but it is not deployed or tested against your Supabase account yet. You must create your own Supabase project and configure it.

Security notes:
- Use only the publishable/anon key in `public/config.js`.
- NEVER put a `service_role` or secret key in browser files.
- Enable Anonymous Sign-Ins in Supabase Auth for visitor chat.
- Review and test RLS policies before public use. The owner should provision admin users manually in Supabase Auth, then insert their IDs into `team_members`.
- Set up rate limiting / abuse protection before opening the visitor widget to the public.
- Enable Realtime for `conversations` and `messages`.
- This first version supports one team/workspace and up to five admins by adding team_members records. It does not yet include file uploads, typing indicators, assignment controls or notifications.

## Setup overview
1. Create a Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Insert a team row: `insert into public.teams(name) values ('DEMIRE LIVECHAT') returning id;`
4. In Supabase Auth, create your owner login. Copy its Auth user UUID.
5. Insert owner membership, replacing UUIDs:
   `insert into public.team_members(id,team_id,display_name,role) values ('OWNER_AUTH_UUID','TEAM_UUID','Owner','owner');`
6. In Project Settings > API, copy Project URL and publishable/anon key into `public/config.js`. Paste the returned team UUID into `TEAM_ID`.
7. Enable Anonymous Sign-Ins in Authentication settings.
8. Enable Realtime for `public.conversations` and `public.messages`.
9. Deploy the `public` folder as a static site on Vercel. The deployment receives a `.vercel.app` URL.
10. Open `/` for admin panel and `/widget.html` for the visitor widget.

## Add admins
Create each admin in Supabase Authentication (email/password), then add a `team_members` row with role `admin` and the same TEAM_UUID. Limit to five total team members (owner + four admins) operationally.
