-- λ Lab: authenticated community schema
-- Supabase Dashboard > SQL Editor에서 전체 실행하세요.
-- 기존 v2 데이터베이스에도 적용할 수 있도록 user_id 컬럼과 정책을 갱신합니다.

create extension if not exists pgcrypto;

create table if not exists public.topics (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('logic','calculus','simulation','graph-art','other-math')),
  title text not null check (char_length(title) between 1 and 100),
  description text not null default '',
  author text not null default 'Member',
  status text not null default 'start' check (status in ('start','progress','done')),
  created_at timestamptz not null default now()
);

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null references public.topics(id) on delete cascade,
  author text not null default 'Member',
  content text not null check (char_length(content) between 1 and 3000),
  created_at timestamptz not null default now()
);

create table if not exists public.attachments (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null references public.topics(id) on delete cascade,
  file_name text not null,
  file_path text not null,
  public_url text not null,
  file_size bigint not null default 0,
  author text not null default 'Member',
  created_at timestamptz not null default now()
);

-- Link new content to Supabase Auth users. Existing rows remain readable.
alter table public.topics add column if not exists user_id uuid references auth.users(id) on delete set null;
alter table public.comments add column if not exists user_id uuid references auth.users(id) on delete set null;
alter table public.attachments add column if not exists user_id uuid references auth.users(id) on delete set null;

alter table public.topics enable row level security;
alter table public.comments enable row level security;
alter table public.attachments enable row level security;

-- Remove previous v2 public-write policies.
drop policy if exists "Anyone can read topics" on public.topics;
drop policy if exists "Anyone can add topics" on public.topics;
drop policy if exists "Anyone can update topic status" on public.topics;
drop policy if exists "Anyone can read comments" on public.comments;
drop policy if exists "Anyone can post comments" on public.comments;
drop policy if exists "Anyone can read attachments" on public.attachments;
drop policy if exists "Anyone can add attachment records" on public.attachments;

drop policy if exists "Topics are public to read" on public.topics;
create policy "Topics are public to read" on public.topics
for select to anon, authenticated using (true);

drop policy if exists "Authenticated users create topics" on public.topics;
create policy "Authenticated users create topics" on public.topics
for insert to authenticated
with check (
  auth.uid() = user_id
  and char_length(title) between 1 and 100
  and category in ('logic','calculus','simulation','graph-art','other-math')
);

drop policy if exists "Owners update topic status" on public.topics;
create policy "Owners update topic status" on public.topics
for update to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id and status in ('start','progress','done'));

drop policy if exists "Comments are public to read" on public.comments;
create policy "Comments are public to read" on public.comments
for select to anon, authenticated using (true);

drop policy if exists "Authenticated users post comments" on public.comments;
create policy "Authenticated users post comments" on public.comments
for insert to authenticated
with check (auth.uid() = user_id and char_length(content) between 1 and 3000);

drop policy if exists "Attachments are public to read" on public.attachments;
create policy "Attachments are public to read" on public.attachments
for select to anon, authenticated using (true);

drop policy if exists "Authenticated users add attachment records" on public.attachments;
create policy "Authenticated users add attachment records" on public.attachments
for insert to authenticated
with check (auth.uid() = user_id and file_size between 1 and 10485760);

-- Explicitly remove anonymous write privileges left by the previous schema.
revoke insert, update, delete on public.topics from anon;
revoke insert, update, delete on public.comments from anon;
revoke insert, update, delete on public.attachments from anon;
revoke update, delete on public.topics from authenticated;
grant select on public.topics, public.comments, public.attachments to anon, authenticated;
grant insert on public.topics, public.comments, public.attachments to authenticated;
grant update (status) on public.topics to authenticated;

-- Public bucket allows downloading research files; only logged-in users may upload.
insert into storage.buckets (id, name, public, file_size_limit)
values ('topic-files', 'topic-files', true, 10485760)
on conflict (id) do update set public = true, file_size_limit = 10485760;

drop policy if exists "Public can view topic files" on storage.objects;
drop policy if exists "Public can upload topic files" on storage.objects;
drop policy if exists "Authenticated users upload topic files" on storage.objects;
create policy "Public can view topic files" on storage.objects
for select to anon, authenticated using (bucket_id = 'topic-files');
create policy "Authenticated users upload topic files" on storage.objects
for insert to authenticated with check (bucket_id = 'topic-files');
