-- ============================================================
-- Script SQL pour Supabase — NoteAPP
-- À exécuter dans Supabase Dashboard > SQL Editor
-- ============================================================

-- 1. Table profiles
create table if not exists profiles (
  id uuid references auth.users on delete cascade primary key,
  full_name text,
  phone text,
  email text,
  avatar_url text,
  updated_at timestamp with time zone default now()
);

-- 2. Table tasks
create table if not exists tasks (
  id uuid default gen_random_uuid() primary key,
  title text not null,
  body text not null,
  priority text not null check (priority in ('High', 'Medium', 'Low')),
  user_id uuid references auth.users on delete cascade not null,
  created_at timestamp with time zone default now()
);

-- 3. Activer Row Level Security
alter table profiles enable row level security;
alter table tasks enable row level security;

-- 4. Policies pour profiles
create policy "Users can read own profile"
  on profiles for select using (auth.uid() = id);

create policy "Users can update own profile"
  on profiles for update using (auth.uid() = id);

create policy "Users can upsert own profile"
  on profiles for insert with check (auth.uid() = id);

-- 5. Policies pour tasks
create policy "Users can read own tasks"
  on tasks for select using (auth.uid() = user_id);

create policy "Users can create own tasks"
  on tasks for insert with check (auth.uid() = user_id);

create policy "Users can update own tasks"
  on tasks for update using (auth.uid() = user_id);

create policy "Users can delete own tasks"
  on tasks for delete using (auth.uid() = user_id);

-- 6. Trigger : créer automatiquement un profil à l'inscription
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, new.raw_user_meta_data->>'full_name');
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 7. Storage bucket pour les photos de profil
insert into storage.buckets (id, name, public)
  values ('avatars', 'avatars', true)
  on conflict (id) do nothing;

-- 8. Storage policies
create policy "Avatar images are publicly accessible"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "Users can upload their own avatar"
  on storage.objects for insert
  with check (bucket_id = 'avatars' and auth.uid()::text = (storage.foldername(name))[1]);

create policy "Users can update their own avatar"
  on storage.objects for update
  using (bucket_id = 'avatars' and auth.uid()::text = (storage.foldername(name))[1]);
