-- Always Bready mail (@alwaysbready.me): inbox, sent log and private attachments.
-- Separate from Polybelle's pb_* mail tables in the same Supabase project.
create table public.ab_admins (email text primary key check (email = lower(email)));
alter table public.ab_admins enable row level security;
revoke all on public.ab_admins from anon, authenticated;
insert into public.ab_admins (email) values ('joannavarro57@gmail.com');

create function public.ab_is_admin() returns boolean
  language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ab_admins a
                 where a.email = lower(coalesce(auth.jwt() ->> 'email', '')));
$$;
revoke all on function public.ab_is_admin() from public, anon;
grant execute on function public.ab_is_admin() to authenticated, service_role;

create table public.ab_inbox (
  id            uuid primary key default gen_random_uuid(),
  resend_id     text not null unique,
  received_at   timestamptz not null default now(),
  from_address  text not null,
  from_name     text,
  to_addresses  text[] not null default '{}',
  cc_addresses  text[] not null default '{}',
  received_for  text[] not null default '{}',
  reply_to      text[] not null default '{}',
  subject       text not null default '',
  body_text     text,
  body_html     text,
  message_id    text,
  "references"  text,
  attachments   jsonb not null default '[]',
  auth          jsonb,
  is_read       boolean not null default false,
  archived      boolean not null default false,
  replied_at    timestamptz
);
create index ab_inbox_received_at_idx on public.ab_inbox (received_at desc);

create table public.ab_emails (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  sent_by      text not null,
  from_address text not null,
  to_addresses text[] not null,
  cc_addresses text[] not null default '{}',
  reply_to     text,
  subject      text not null,
  body         text not null,
  attachments  text[] not null default '{}',
  inbox_id     uuid references public.ab_inbox(id) on delete set null,
  status       text not null check (status in ('Sent', 'Failed')),
  provider_id  text,
  error        text
);
create index ab_emails_created_at_idx on public.ab_emails (created_at desc);
create index ab_emails_inbox_id_idx on public.ab_emails (inbox_id);

alter table public.ab_inbox enable row level security;
alter table public.ab_emails enable row level security;
revoke all on public.ab_inbox, public.ab_emails from anon, authenticated;
grant select, delete on public.ab_inbox, public.ab_emails to authenticated;
grant update (is_read, archived) on public.ab_inbox to authenticated;

create policy ab_inbox_read on public.ab_inbox for select to authenticated using ((select public.ab_is_admin()));
create policy ab_inbox_update on public.ab_inbox for update to authenticated
  using ((select public.ab_is_admin())) with check ((select public.ab_is_admin()));
create policy ab_inbox_delete on public.ab_inbox for delete to authenticated using ((select public.ab_is_admin()));
create policy ab_emails_read on public.ab_emails for select to authenticated using ((select public.ab_is_admin()));
create policy ab_emails_delete on public.ab_emails for delete to authenticated using ((select public.ab_is_admin()));

insert into storage.buckets (id, name, public, file_size_limit) values ('ab-inbox', 'ab-inbox', false, 26214400);
create policy "Always Bready reads inbox files" on storage.objects for select to authenticated
  using (bucket_id = 'ab-inbox' and (select public.ab_is_admin()));
create policy "Always Bready deletes inbox files" on storage.objects for delete to authenticated
  using (bucket_id = 'ab-inbox' and (select public.ab_is_admin()));
