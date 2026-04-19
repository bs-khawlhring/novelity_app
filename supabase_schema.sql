-- ============================================================
-- NOVELITY APP — SUPABASE DATABASE SCHEMA
-- Run this in: Supabase Dashboard > SQL Editor > New Query
-- ============================================================

-- Enable UUID generation
create extension if not exists "uuid-ossp";

-- ─── PROFILES ─────────────────────────────────────────────────
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null,
  avatar_url text,
  current_streak int default 0,
  last_active_at timestamptz default now(),
  created_at timestamptz default now()
);

-- Auto-create profile on signup
create or replace function handle_new_user()
returns trigger as $$
begin
  insert into profiles (id, full_name, email)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'Reader'),
    new.email
  );
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure handle_new_user();

-- ─── BOOKS ────────────────────────────────────────────────────
create table if not exists books (
  id uuid primary key default uuid_generate_v4(),
  title text not null,
  author text not null,
  description text,
  cover_url text,
  qr_code text unique,
  total_pages int default 0,
  language text default 'en',
  tags text[] default '{}',
  created_at timestamptz default now()
);

-- ─── PAGES ────────────────────────────────────────────────────
create table if not exists pages (
  id uuid primary key default uuid_generate_v4(),
  book_id uuid not null references books(id) on delete cascade,
  page_number int not null,
  text text not null,
  scene_type text,
  animation_key text,
  audio_url text,
  created_at timestamptz default now(),
  unique(book_id, page_number)
);

-- Full-text search index on page text
create index if not exists pages_text_fts on pages
  using gin(to_tsvector('english', text));

-- ─── QUIZZES ──────────────────────────────────────────────────
create table if not exists quizzes (
  id uuid primary key default uuid_generate_v4(),
  page_id uuid not null references pages(id) on delete cascade,
  question text not null,
  options text[] not null,
  correct_index int not null,
  explanation text,
  created_at timestamptz default now()
);

-- ─── QUIZ RESULTS ─────────────────────────────────────────────
create table if not exists quiz_results (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references profiles(id) on delete cascade,
  quiz_id uuid not null references quizzes(id) on delete cascade,
  correct boolean not null,
  answered_at timestamptz default now()
);

-- ─── USER PROGRESS ────────────────────────────────────────────
create table if not exists user_progress (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references profiles(id) on delete cascade,
  book_id uuid not null references books(id) on delete cascade,
  current_page int default 0,
  total_pages_read int default 0,
  quizzes_completed int default 0,
  correct_answers int default 0,
  last_read_at timestamptz default now(),
  unique(user_id, book_id)
);

-- ─── RPC: increment_quiz_stats ────────────────────────────────
create or replace function increment_quiz_stats(
  p_user_id uuid,
  p_correct boolean
)
returns void as $$
begin
  -- We need the book_id; use a general update across all progress rows
  -- or you can pass book_id as a param for more precision
  update user_progress
  set
    quizzes_completed = quizzes_completed + 1,
    correct_answers = correct_answers + (case when p_correct then 1 else 0 end)
  where user_id = p_user_id
  order by last_read_at desc
  limit 1;
end;
$$ language plpgsql security definer;

-- ─── ROW LEVEL SECURITY ───────────────────────────────────────
alter table profiles enable row level security;
alter table user_progress enable row level security;
alter table quiz_results enable row level security;

-- Profiles: users see only their own
create policy "Users can view own profile"
  on profiles for select using (auth.uid() = id);

create policy "Users can update own profile"
  on profiles for update using (auth.uid() = id);

-- Progress: users manage only their own
create policy "Users can manage own progress"
  on user_progress for all using (auth.uid() = user_id);

-- Quiz results: users manage only their own
create policy "Users can manage own quiz results"
  on quiz_results for all using (auth.uid() = user_id);

-- Books & pages: readable by all authenticated users
create policy "Authenticated users can read books"
  on books for select using (auth.role() = 'authenticated');

create policy "Authenticated users can read pages"
  on pages for select using (auth.role() = 'authenticated');

create policy "Authenticated users can read quizzes"
  on quizzes for select using (auth.role() = 'authenticated');

-- ─── STORAGE BUCKETS ──────────────────────────────────────────
-- Run these in: Supabase Dashboard > Storage > New Bucket (or via SQL)
insert into storage.buckets (id, name, public)
values
  ('book-covers', 'book-covers', true),
  ('animations', 'animations', true),
  ('audio', 'audio', true)
on conflict do nothing;

-- ─── SAMPLE DATA ──────────────────────────────────────────────
insert into books (title, author, description, total_pages, language) values
(
  'The Enchanted Forest',
  'Novelity Demo',
  'A magical journey through a forest where animals can speak and trees hold ancient secrets.',
  5,
  'en'
),
(
  'The Crystal Cave',
  'Novelity Demo',
  'An adventurer discovers a cave filled with glowing crystals and mysterious creatures.',
  4,
  'en'
);

-- Insert sample page (replace book_id with actual UUID after inserting books)
-- INSERT INTO pages (book_id, page_number, text, animation_key) VALUES
-- ('<book_uuid>', 1, 'Deep in the forest, the trees whispered ancient secrets...', 'forest_scene');
