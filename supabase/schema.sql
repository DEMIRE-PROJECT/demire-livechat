-- DEMIRE LIVECHAT — Supabase schema
-- Run in Supabase SQL Editor. Replace TEAM_ID after creating the team row.
create extension if not exists pgcrypto;
create table if not exists public.teams (
 id uuid primary key default gen_random_uuid(), name text not null default 'DEMIRE LIVECHAT',
 created_at timestamptz not null default now()
);
create table if not exists public.team_members (
 id uuid primary key references auth.users(id) on delete cascade,
 team_id uuid not null references public.teams(id) on delete cascade,
 display_name text not null, role text not null check(role in ('owner','admin')),
 created_at timestamptz not null default now()
);
create table if not exists public.visitors (
 id uuid primary key default gen_random_uuid(),
 team_id uuid not null references public.teams(id) on delete cascade,
 auth_user_id uuid not null unique references auth.users(id) on delete cascade,
 display_name text not null default 'Pengunjung',
 created_at timestamptz not null default now()
);
create table if not exists public.conversations (
 id uuid primary key default gen_random_uuid(),
 team_id uuid not null references public.teams(id) on delete cascade,
 visitor_id uuid not null references public.visitors(id) on delete cascade,
 assigned_admin uuid references auth.users(id) on delete set null,
 status text not null default 'open' check(status in ('open','pending','closed')),
 last_message_at timestamptz not null default now(),
 created_at timestamptz not null default now()
);
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(),
 conversation_id uuid not null references public.conversations(id) on delete cascade,
 sender_type text not null check(sender_type in ('visitor','admin')),
 sender_id uuid not null references auth.users(id) on delete cascade,
 body text not null check(length(body) between 1 and 4000),
 created_at timestamptz not null default now()
);
create index if not exists conv_team_last_idx on public.conversations(team_id,last_message_at desc);
create index if not exists msg_conv_created_idx on public.messages(conversation_id,created_at);

alter table public.teams enable row level security;
alter table public.team_members enable row level security;
alter table public.visitors enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

-- Team members can read their own membership record.
create policy "member reads own membership" on public.team_members for select to authenticated using (id=auth.uid());
-- Admins can read their own team's conversations and visitor details.
create policy "team members read team conversations" on public.conversations for select to authenticated
using (exists(select 1 from public.team_members m where m.id=auth.uid() and m.team_id=conversations.team_id));
create policy "team members update team conversations" on public.conversations for update to authenticated
using (exists(select 1 from public.team_members m where m.id=auth.uid() and m.team_id=conversations.team_id))
with check (exists(select 1 from public.team_members m where m.id=auth.uid() and m.team_id=conversations.team_id));
create policy "team members read team visitors" on public.visitors for select to authenticated
using (exists(select 1 from public.team_members m where m.id=auth.uid() and m.team_id=visitors.team_id));
create policy "visitor reads own visitor record" on public.visitors for select to authenticated using (auth_user_id=auth.uid());
create policy "visitor creates own visitor record" on public.visitors for insert to authenticated with check (auth_user_id=auth.uid());
create policy "team members read team messages" on public.messages for select to authenticated
using (exists(select 1 from public.conversations c join public.team_members m on m.team_id=c.team_id where c.id=messages.conversation_id and m.id=auth.uid()));
create policy "visitors read own conversation messages" on public.messages for select to authenticated
using (exists(select 1 from public.conversations c join public.visitors v on v.id=c.visitor_id where c.id=messages.conversation_id and v.auth_user_id=auth.uid()));
create policy "admins send team messages" on public.messages for insert to authenticated
with check (sender_type='admin' and sender_id=auth.uid() and exists(
 select 1 from public.conversations c join public.team_members m on m.team_id=c.team_id
 where c.id=messages.conversation_id and m.id=auth.uid()));
create policy "visitors send own messages" on public.messages for insert to authenticated
with check (sender_type='visitor' and sender_id=auth.uid() and exists(
 select 1 from public.conversations c join public.visitors v on v.id=c.visitor_id
 where c.id=messages.conversation_id and v.auth_user_id=auth.uid()));
create policy "visitor creates conversation" on public.conversations for insert to authenticated
with check (exists(select 1 from public.visitors v where v.id=conversations.visitor_id and v.auth_user_id=auth.uid() and v.team_id=conversations.team_id));
-- Visitors can read their own conversation (used to establish the session).
create policy "visitor reads own conversation" on public.conversations for select to authenticated
using (exists(select 1 from public.visitors v where v.id=conversations.visitor_id and v.auth_user_id=auth.uid()));
-- No public write access to teams or team_members. Create/invite admin users in Supabase Auth,
-- then insert their user UUID, team UUID, display name and role into team_members as owner.

-- After schema setup, enable Realtime for public.conversations and public.messages
-- from Supabase Dashboard > Database > Publications / Realtime.
