# DEROULE — Cours Flutter + Supabase (2h)
## Gestion de Profil et CRUD Tâches avec API REST

---

## Objectifs pedagogiques

A la fin de ce cours, l'etudiant sera capable de :
1. Creer des modeles de donnees Dart avec serialisation JSON
2. Implementer un service API pour communiquer avec Supabase
3. Construire une page de profil avec edition et upload de photo
4. Realiser un CRUD complet (Create, Read, Update, Delete) via une API REST
5. Utiliser `FutureBuilder` pour afficher des donnees asynchrones
6. Gerer la navigation avec passage d'arguments entre pages
7. Securer une base de donnees avec Row Level Security (RLS)

---

## Partie 1 — Architecture du projet et modèles de donnees (30 min)

### 1.1 Structure des fichiers

```
lib/
├── models/
│   ├── profile.dart        ← Modele de donnees du profil
│   └── task.dart           ← Modele de donnees des taches
├── services/
│   └── task_service.dart   ← Couche API (CRUD)
├── auth/
│   └── login.dart          ← Connexion
├── config/
│   └── supabase_config.dart
├── onboarding/
│   └── screen_*.dart
├── profile.dart            ← Page de profil
├── task_form.dart          ← Formulaire creation/modification tache
├── home.dart               ← Page principale (listing taches)
└── main.dart               ← Point d'entree et routes
```

**Concept cle : Separation des responsabilites**
- `models/` : les donnees (structure, types)
- `services/` : la logique d'acces aux donnees (API)
- les fichiers a la racine de `lib/` : les pages (UI)

### 1.2 Les modeles de donnees

#### Modele Profile (`lib/models/profile.dart`)

```dart
class Profile {
  final String id;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? avatarUrl;

  Profile({
    required this.id,
    this.fullName,
    this.phone,
    this.email,
    this.avatarUrl,
  });
  // ...
}
```

**Points a expliquer aux etudiants :**

- **`final`** : les champs sont immutables. Un objet `Profile` ne change jamais apres creation. Pour modifier, on cree un nouvel objet avec `copyWith`.
- **`required` vs optionnels** : `id` est obligatoire (PK dans la base). Les autres champs sont optionnels (`?`) car ils peuvent etre nuls lors de la premiere connexion.
- **`factory constructor`** : `Profile.fromJson()` est un constructeur nomme qui cree un objet a partir d'un `Map<String, dynamic>` (format JSON de Supabase).

**Sérialisation JSON — Les 3 methodes :**

```dart
// 1. fromJson : JSON (Map) → Objet Dart
factory Profile.fromJson(Map<String, dynamic> json) {
  return Profile(
    id: json['id'] as String,
    fullName: json['full_name'] as String?,
    // ...
  );
}

// 2. toJson : Objet Dart → JSON (Map)
Map<String, dynamic> toJson() {
  return {
    'id': id,
    'full_name': fullName,  // attention : snake_case cote SQL
    // ...
  };
}

// 3. copyWith : creer une copie modifiee (immutabilite)
Profile copyWith({String? fullName, String? avatarUrl}) {
  return Profile(
    id: id,  // on garde les anciennes valeurs
    fullName: fullName ?? this.fullName,  // ?? = operateur null-coalescing
    avatarUrl: avatarUrl ?? this.avatarUrl,
  );
}
```

**Convention de nommage :** Les cles JSON utilisent `snake_case` (convention SQL/Supabase) tandis que les champs Dart utilisent `camelCase` (convention Dart). La conversion se fait dans `fromJson` / `toJson`.

#### Modele Task (`lib/models/task.dart`)

```dart
class Task {
  final String id;
  final String title;
  final String body;
  final String priority;
  final String userId;
  final DateTime createdAt;
  // ...
}
```

**Points a expliquer :**

- **`DateTime.parse()`** : convertit une chaine ISO 8601 (`"2024-03-28T10:30:00Z"`) en objet `DateTime`.
- **`toIso8601String()`** : fait l'inverse, `DateTime` → chaine.
- **Methodes separees pour insert/update** : `toInsertJson()` exclut `id` (genere par la base) et `created_at` (auto). `toUpdateJson()` ne contient que les champs modifiables.

**Exercice pour les etudiants :** Creer un modele `Category` avec `id`, `name`, `color`, `createdAt`, avec les 3 methodes de serialisation.

---

## Partie 2 — Service API et Supabase (30 min)

### 2.1 Qu'est-ce que Supabase ?

Supabase est une alternative open-source a Firebase. Il fournit :
- **Authentification** (email/password, Google, etc.)
- **Base de donnees PostgreSQL** (avec acces REST automatique)
- **Stockage de fichiers** (Storage)
- **Temps reel** (Realtime subscriptions)

L'API REST est automatiquement generee a partir des tables PostgreSQL. Quand on ecrit :
```dart
_supabase.from('tasks').select()
```
Supabase traduit cela en requete SQL : `SELECT * FROM tasks`

### 2.2 Le service TaskService (`lib/services/task_service.dart`)

#### Principe d'injection de dependance

```dart
class TaskService {
  final SupabaseClient _client = Supabase.instance.client;
  // ...
}
```

Le service obtient le client Supabase via le singleton `Supabase.instance.client`. Ce client est initialise une seule fois dans `main.dart`.

#### Les 4 operations CRUD

**CREATE — Creer une tache**

```dart
Future<Task> createTask(String title, String body, String priority) async {
  final task = Task(
    id: '',
    title: title,
    body: body,
    priority: priority,
    userId: _userId,
    createdAt: DateTime.now(),
  );

  final response = await _client
      .from(_table)
      .insert(task.toInsertJson())  // INSERT INTO tasks (...)
      .select()                     
      .single();                    

  return Task.fromJson(response);
}
```

**Explication de la chaine Supabase :**

| Methode Dart | Equivalent SQL |
|---|---|
| `.from('tasks')` | `FROM tasks` |
| `.insert({...})` | `INSERT INTO tasks VALUES (...)` |
| `.select()` | `RETURNING *` (retourne l'enregistrement cree) |
| `.single()` | S'attend a exactement 1 resultat |

**READ — Recuperer les taches**

```dart
Future<List<Task>> fetchTasks() async {
  final response = await _client
      .from(_table)
      .select()                          // SELECT *
      .eq('user_id', _userId)            // WHERE user_id = '...'
      .order('created_at', ascending: false);  // ORDER BY created_at DESC

  return (response as List)
      .map((json) => Task.fromJson(json as Map<String, dynamic>))
      .toList();
}
```

**Concept : `.map()` et `.toList()`**
`.map()` transforme chaque element de la liste. Ici, on convertit chaque `Map` JSON en objet `Task`. `.toList()` materialise le `Iterable` en `List`.

**UPDATE — Modifier une tache**

```dart
Future<Task> updateTask(Task task) async {
  final response = await _client
      .from(_table)
      .update(task.toUpdateJson())  // SET title = ..., body = ..., priority = ...
      .eq('id', task.id)            // WHERE id = '...'
      .eq('user_id', _userId)       // AND user_id = '...' (securite)
      .select()
      .single();

  return Task.fromJson(response);
}
```

**DELETE — Supprimer une tache**

```dart
Future<void> deleteTask(String id) async {
  await _client
      .from(_table)
      .delete()                     // DELETE FROM tasks
      .eq('id', id)                 // WHERE id = '...'
      .eq('user_id', _userId);      // AND user_id = '...'
}
```

#### Securite cote service

```dart
String get _userId {
  final uid = _client.auth.currentUser?.id;
  if (uid == null) throw Exception('Utilisateur non connecte');
  return uid;
}
```

Ce getter est appele avant chaque operation. Si l'utilisateur n'est pas connecte, une exception est levee. De plus, chaque requete filtre par `user_id` pour s'assurer qu'un utilisateur ne touche qu'a ses propres donnees (defense en profondeur, en complement du RLS).

**Exercice :** Creer un service `ProfileService` avec `fetchProfile()`, `updateProfile()`, `uploadAvatar()`.

---

## Partie 3 — Page de profil avec upload de photo (30 min)

### 3.1 Le cycle de vie StatefulWidget

```dart
class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    _loadProfile();  // Chargement des donnees au demarrage
  }

  @override
  void dispose() {
    _nameController.dispose();  // Nettoyage des ressources
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}
```

**Les 3 methodes du cycle de vie a retenir :**

| Methode | Quand | Usage |
|---|---|---|
| `initState()` | Widget insere dans l'arbre pour la 1ere fois | Charger des donnees, initialiser les controleurs |
| `didChangeDependencies()` | Dependances changent (ex: InheritedWidget) | Lire les arguments de route |
| `dispose()` | Widget retire de l'arbre | Liberer les ressources (controllers, streams) |

### 3.2 Les TextEditingController

```dart
final _nameController = TextEditingController();
final _phoneController = TextEditingController();
final _emailController = TextEditingController();
```

Un `TextEditingController` permet de :
- **Lire** la valeur d'un champ : `_nameController.text`
- **Ecrire** une valeur : `_nameController.text = 'Jean'`
- **Ecouter** les changements : `_nameController.addListener(...)`

**Obligatoire :** Appeler `dispose()` sur chaque controller pour eviter les fuites memoire.

### 3.3 Les formulaires avec validation

```dart
final _formKey = GlobalKey<FormState>();
```

```dart
Form(
  key: _formKey,  // Cle pour acceder a l'etat du formulaire
  child: Column(children: [
    TextFormField(
      controller: _nameController,
      decoration: const InputDecoration(
        labelText: 'Nom complet',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.person_outline),
      ),
      validator: (value) {  // Fonction de validation
        if (value == null || value.trim().isEmpty) {
          return 'Veuillez entrer votre nom';
        }
        return null;  // null = valide
      },
    ),
  ]),
)
```

**Validation du formulaire :**

```dart
Future<void> _saveProfile() async {
  if (!_formKey.currentState!.validate()) return;  // Declenche tous les validators
  // Si on arrive ici, tous les champs sont valides
  // ...
}
```

**3 types d'InputDecoration :**
- `labelText` : texte flottant au-dessus du champ
- `prefixIcon` : icone a l'interieur, a gauche
- `border: OutlineInputBorder()` : bordure rectangulaire

### 3.4 Upload de photo avec image_picker

```dart
Future<void> _pickAndUploadImage() async {
  // 1. Ouvrir la galerie
  final picker = ImagePicker();
  final XFile? image = await picker.pickImage(
    source: ImageSource.gallery,     // Galerie (vs ImageSource.camera)
    maxWidth: 600,                    // Redimensionner pour optimiser
    maxHeight: 600,
    imageQuality: 80,                 // Compression (0-100)
  );

  if (image == null) return;  // L'utilisateur a annule

  // 2. Lire les octets du fichier
  final fileBytes = await File(image.path).readAsBytes();

  // 3. Generer un chemin unique
  final filePath = '$uid/${uid}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

  // 4. Uploader vers Supabase Storage
  await _supabase.storage.from('avatars').uploadBinary(
    filePath,
    fileBytes,
    fileOptions: FileOptions(contentType: 'image/$fileExt'),
  );

  // 5. Obtenir l'URL publique
  final avatarUrl = _supabase.storage.from('avatars').getPublicUrl(filePath);

  // 6. Sauvegarder l'URL dans la table profiles
  await _supabase.from('profiles').update({'avatar_url': avatarUrl}).eq('id', uid);
}
```

**Flux de donnees pour l'upload :**

```
Galerie → XFile → readAsBytes() → uploadBinary() → Supabase Storage
                                                      ↓
Table profiles ← update(avatar_url) ← getPublicUrl()
```

### 3.5 Le widget Stack pour superposer des elements

```dart
Stack(
  alignment: Alignment.bottomRight,
  children: [
    CircleAvatar(radius: 60, ...),           // Photo de fond
    Positioned(                               // Bouton edit en surimpression
      bottom: 0,
      right: 0,
      child: GestureDetector(
        onTap: _pickAndUploadImage,
        child: Container(
          decoration: BoxDecoration(shape: BoxShape.circle),
          child: Icon(Icons.edit),
        ),
      ),
    ),
  ],
)
```

- **`Stack`** : empile les widgets les uns sur les autres (comme `position: absolute` en CSS).
- **`Positioned`** : positionne un enfant dans le Stack avec des coordonnees precises.
- **`GestureDetector`** : detecte les taps sans fournir de feedback visuel (contrairement a `InkWell`).

### 3.6 Les etats de chargement

```dart
bool _loading = true;
bool _saving = false;
bool _uploading = false;
```

3 etats differents pour 3 operations asynchrones independantes. On utilise ces booleens pour :
- Afficher un `CircularProgressIndicator` a la place du contenu
- Desactiver les boutons pendant l'operation (`onPressed: _saving ? null : _save`)
- Changer l'icone du bouton photo (edit → spinner)

**Pattern courant avec ElevatedButton :**
```dart
child: _saving
    ? CircularProgressIndicator()  // Spinner pendant le chargement
    : Text('Enregistrer'),         // Texte normal
```

**Exercice :** Ajouter un champ "Adresse" avec validation (minimum 5 caracteres) au formulaire de profil.

---

## Partie 4 — CRUD taches et navigation (30 min)

### 4.1 FutureBuilder — Affichage de donnees asynchrones

```dart
FutureBuilder<List<Task>>(
  future: _tasksFuture,  // Le Future a ecouter
  builder: (context, snapshot) {
    // Etat 1 : en cours de chargement
    if (snapshot.connectionState == ConnectionState.waiting) {
      return CircularProgressIndicator();
    }

    // Etat 2 : erreur
    if (snapshot.hasError) {
      return Text('Erreur: ${snapshot.error}');
    }

    // Etat 3 : donnees recues
    final tasks = snapshot.data ?? [];
    return ListView.builder(...);
  },
)
```

**Les 4 ConnectionState possibles :**

| Etat | Signification |
|---|---|
| `none` | Pas de Future |
| `waiting` | Future en cours d'execution |
| `active` | Stream a emis une valeur (pas pour les Future) |
| `done` | Future termine (avec ou sans erreur) |

**Difference entre Future et Stream :**
- `Future` : une seule valeur asynchrone (comme une promesse JS)
- `Stream` : une sequence de valeurs asynchrones (comme un Observable)

### 4.2 Recharger les donnees

```dart
late Future<List<Task>> _tasksFuture;

void _refreshTasks() {
  setState(() {
    _tasksFuture = _taskService.fetchTasks();  // Nouveau Future
  });
}
```

`setState()` declenche un nouveau `build()`. Le `FutureBuilder` ecoute le nouveau `future` et reaffiche le loading → donnees.

**Quand recharger ?**
- Apres creation d'une tache
- Apres modification
- Apres suppression
- Apres retour d'une autre page (`Navigator.pop` avec resultat)

### 4.3 Navigation avec arguments

**Envoyer un argument :**
```dart
// Mode creation (sans argument)
Navigator.pushNamed(context, "/task-form");

// Mode modification (avec la tache en argument)
Navigator.pushNamed(context, "/task-form", arguments: task);
```

**Recevoir l'argument** dans `task_form.dart` :
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  if (!_initialized) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Task) {
      _existingTask = args;  // On est en mode modification
    }
    _initialized = true;
  }
}
```

**Pourquoi `didChangeDependencies` et pas `initState` ?**
Parce que `ModalRoute.of(context)` depend du contexte de navigation, qui n'est pas encore disponible dans `initState`.

**Retourner un resultat :**
```dart
// Dans task_form.dart, apres sauvegarde
Navigator.pop(context, true);  // Retourne true = donnees modifiees

// Dans home.dart, en attendant le retour
final result = await Navigator.pushNamed(context, "/task-form");
if (result == true) _refreshTasks();  // Recharger si modification
```

### 4.4 Le mode dual creation/modification

```dart
bool get _isEditMode => _existingTask != null;

// Titre de l'AppBar dynamique
title: Text(_isEditMode ? 'Modification' : 'Creation'),

// Bouton de sauvegarde dynamique
child: Text(_isEditMode ? 'Modifier' : 'Creer'),

// Logique de sauvegarde
if (_isEditMode) {
  await _taskService.updateTask(updated);
} else {
  await _taskService.createTask(title, body, priority);
}
```

Un seul formulaire sert aux deux operations. La distinction se fait sur la presence ou non d'une tache existante.

### 4.5 AlertDialog pour confirmation

```dart
Future<void> _confirmDelete(Task task) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Supprimer la tache'),
      content: Text('Voulez-vous vraiment supprimer "${task.title}" ?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await _taskService.deleteTask(task.id);
    _refreshTasks();
  }
}
```

`showDialog` retourne la valeur passee a `Navigator.pop()`. C'est le meme mecanisme que la navigation entre pages, mais dans une boite de dialogue modale.

### 4.6 Les routes nommees dans main.dart

```dart
routes: {
  "/home": (context) => const Home(),
  "/login": (context) => const LoginScreen(),
  "/profile": (context) => const ProfilePage(),
  "/task-form": (context) => const TaskFormPage(),
},
```

**2 facons de naviguer :**

| Methode | Usage |
|---|---|
| `Navigator.pushNamed(context, "/route")` | Navigation par nom de route |
| `Navigator.push(context, MaterialPageRoute(...))` | Navigation directe avec widget |

Les routes nommees sont plus maintenables et permettent de passer des arguments via `arguments`.

**Exercice :** Ajouter une fonctionnalite de recherche/filtre sur la liste des taches.

---

## Annexes — SQL Supabase

### Schema de la base de donnees

```
auth.users (table Supabase)
    ↓ (1:1)
profiles
    id (PK, FK → auth.users)
    full_name
    phone
    email
    avatar_url
    updated_at

auth.users (table Supabase)
    ↓ (1:N)
tasks
    id (PK, UUID genere)
    title
    body
    priority (CHECK: High/Medium/Low)
    user_id (FK → auth.users)
    created_at
```

### Row Level Security (RLS)

RLS est un mecanisme PostgreSQL qui filtre automatiquement les lignes selon des regles.

```sql
-- Seul le proprietaire peut lire ses taches
create policy "Users can read own tasks"
  on tasks for select using (auth.uid() = user_id);
```

`auth.uid()` est une fonction Supabase qui retourne l'ID de l'utilisateur authentifie dans la requete courante (via le token JWT).

**Sans RLS :** tout utilisateur avec la cle anon pourrait lire toutes les donnees.
**Avec RLS :** chaque requete est filtree automatiquement. L'utilisateur ne voit que ses propres taches.

### Triggers PostgreSQL

```sql
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, new.raw_user_meta_data->>'full_name');
  return new;
end;
$$ language plpgsql security definer;
```

Ce trigger se declenche automatiquement apres chaque insertion dans `auth.users`. Il cree un profil vide pour le nouvel utilisateur. `NEW` contient la ligne qui vient d'etre inseree.

### Supabase Storage

Le Storage fonctionne comme un systeme de fichiers :
- **Bucket** = dossier racine (equivalent d'un disque)
- **Path** = chemin du fichier dans le bucket (`userId/filename.jpg`)
- **Policies** = regles d'acces (lecture, ecriture)

```sql
-- Seul l'utilisateur peut uploader dans son propre dossier
create policy "Users can upload their own avatar"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );
```

`(storage.foldername(name))[1]` extrait le premier segment du chemin. Si le fichier est `abc123/photo.jpg`, le premier segment est `abc123` (l'ID utilisateur).

---

## Resume des concepts par fichier

| Fichier | Concepts |
|---|---|
| `lib/models/profile.dart` | Classe Dart, constructeur factory, serialisation JSON, immutabilite, copyWith |
| `lib/models/task.dart` | DateTime, methodes separees insert/update, mapping snake_case → camelCase |
| `lib/services/task_service.dart` | Couche de service, CRUD async/await, Supabase queries, filtrage par utilisateur |
| `lib/profile.dart` | StatefulWidget, TextEditingController, Form/validator, Stack/Positioned, image_picker, Supabase Storage, upsert |
| `lib/task_form.dart` | Formulaire dual (create/update), arguments de route, DropdownButtonFormField, validation |
| `lib/home.dart` | FutureBuilder, ListView.builder, AlertDialog, FloatingActionButton, navigation avec retour de resultat |
| `lib/main.dart` | Routes nommees, initialisation Supabase, StreamBuilder pour auth, named routes avec arguments |
| `supabase_setup.sql` | CREATE TABLE, RLS policies, triggers, Storage bucket/policies |
