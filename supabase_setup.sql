-- ==========================================================
-- إعداد قاعدة بيانات Supabase للوحة متابعة جمعية عمرو ورداني
-- شغّل هذا الكود مرة واحدة فقط داخل: Supabase → SQL Editor → New query → Run
-- ==========================================================

-- 1) إنشاء جدول حفظ بيانات الجمعية لكل مستخدم
create table if not exists public.gameya_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- 2) تفعيل الحماية (Row Level Security) بحيث كل مستخدم يشوف ويعدّل بياناته فقط
alter table public.gameya_state enable row level security;

drop policy if exists "Users can read own gameya state" on public.gameya_state;
create policy "Users can read own gameya state"
  on public.gameya_state
  for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own gameya state" on public.gameya_state;
create policy "Users can insert own gameya state"
  on public.gameya_state
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own gameya state" on public.gameya_state;
create policy "Users can update own gameya state"
  on public.gameya_state
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own gameya state" on public.gameya_state;
create policy "Users can delete own gameya state"
  on public.gameya_state
  for delete
  using (auth.uid() = user_id);

-- 3) تحديث updated_at تلقائياً عند كل تعديل
create or replace function public.handle_gameya_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_gameya_updated_at on public.gameya_state;
create trigger set_gameya_updated_at
  before update on public.gameya_state
  for each row
  execute function public.handle_gameya_updated_at();

-- 4) تفعيل المزامنة الفورية (Realtime) بين الموبايل والكمبيوتر
do $$
begin
  alter publication supabase_realtime add table public.gameya_state;
exception
  when duplicate_object then null;
  when undefined_object then null;
end $$;
