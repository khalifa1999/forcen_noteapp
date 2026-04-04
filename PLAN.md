# Plan d'implémentation — Profil & CRUD Tâches
## Phase 1 : Bases de données Supabase
### Script SQL à exécuter dans Supabase SQL Editor
```sql
-- Table profiles
create table profiles (
  id uuid references auth.users on delete cascade primary key,
  full_name text,
  phone text,
  email text,
  avatar_url text,
  updated_at timestamp with time zone default now()
);
-- Table tasks
create table tasks (
  id uuid default gen_random_uuid() primary key,
  title text not null,
  body text not null,
  priority text not null check (priority in ('High', 'Medium', 'Low')),
  user_id uuid references auth.users on delete cascade not null,
  created_at timestamp with time zone default now()
);
-- RLS policies
alter table profiles enable row level security;
alter table tasks enable row level security;
create policy "Users can read own profile" on profiles for select using (auth.uid() = id);
create policy "Users can update own profile" on profiles for update using (auth.uid() = id);
create policy "Users can upsert own profile" on profiles for insert with check (auth.uid() = id);
create policy "Users can read own tasks" on tasks for select using (auth.uid() = user_id);
create policy "Users can create own tasks" on tasks for insert with check (auth.uid() = user_id);
create policy "Users can update own tasks" on tasks for update using (auth.uid() = user_id);
create policy "Users can delete own tasks" on tasks for delete using (auth.uid() = user_id);
-- Trigger: auto-create profile on signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, new.raw_user_meta_data->>'full_name');
  return new;
end;
$$ language plpgsql security definer;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
-- Storage bucket for avatars
insert into storage.buckets (id, name, public) values ('avatars', 'avatars', true);
create policy "Avatar images are publicly accessible" on storage.objects
  for select using (bucket_id = 'avatars');
create policy "Users can upload their own avatar" on storage.objects
  for insert with check (bucket_id = 'avatars' and auth.uid()::text = (storage.foldername(name))[1]);
create policy "Users can update their own avatar" on storage.objects
  for update using (bucket_id = 'avatars' and auth.uid()::text = (storage.foldername(name))[1]);
---

## Phase 2 : Modèles de données
### 2.1 `lib/models/profile.dart` (Nouveau)
- Classe `Profile` : `id`, `fullName`, `phone`, `email`, `avatarUrl`
- `fromJson(Map)`, `toJson()`
### 2.2 `lib/models/task.dart` (Nouveau)
- Classe `Task` : `id`, `title`, `body`, `priority`, `userId`, `createdAt`
- `fromJson(Map)`, `toJson()`
---
Phase 3 : Service API Tâches
3.1 lib/services/task_service.dart (Nouveau)
- Future<List<Task>> fetchTasks() — SELECT filtré par user_id
- Future<Task> createTask(String title, String body, String priority) — INSERT
- Future<Task> updateTask(Task task) — UPDATE par id
- Future<void> deleteTask(String id) — DELETE par id
- Utilise Supabase.instance.client
---
Phase 4 : Page de Profil
4.1 lib/profile.dart (Nouveau)
- Layout :
  - Avatar circulaire avec icône crayon en overlay
  - Bouton "Changer la photo" → image_picker (galerie uniquement) → upload vers bucket avatars → update avatar_url
  - Formulaire : full_name, phone, email
  - Bouton "Enregistrer" → supabase.from('profiles').upsert(...)
- Chargement initial du profil depuis supabase.from('profiles').select().eq('id', uid).single()
- Navigation retour vers /home
4.2 Dépendance image_picker dans pubspec.yaml
---
Phase 5 : Intégration Navigation
5.1 lib/home.dart — Modifications
- Onglet "Profil" (index 1) → naviguer vers /profile
- Remplacer la liste hardcodée par FutureBuilder + taskService.fetchTasks()
- Bouton supprimer : icône Icons.delete rouge sur chaque Card → AlertDialog de confirmation → deleteTask() + refresh
- FloatingActionButton + → naviguer vers /task-form (mode création)
- Tap sur une tâche → naviguer vers /task-form?task=... (mode modification)
5.2 lib/task_form.dart (Nouveau)
- Formulaire : titre, corps, priorité (dropdown)
- Si task passé en paramètre → mode "Modification", pré-remplissage
- Sinon → mode "Création"
- Bouton sauvegarde → createTask() ou updateTask() → retour /home
5.3 lib/main.dart — Routes ajoutées
- /profile → ProfilePage()
- /task-form → TaskFormPage()
---