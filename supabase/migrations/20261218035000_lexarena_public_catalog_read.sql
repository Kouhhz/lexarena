alter table public.questions enable row level security;
alter table public.question_options enable row level security;
alter table public.glossary_terms enable row level security;
alter table public.glossary_keywords enable row level security;
alter table public.legal_cases enable row level security;
alter table public.case_arguments enable row level security;
alter table public.shop_items enable row level security;

grant select on public.questions, public.question_options,
  public.glossary_terms, public.glossary_keywords,
  public.legal_cases, public.case_arguments, public.shop_items
  to anon, authenticated;

drop policy if exists lexarena_public_catalog_read on public.questions;
create policy lexarena_public_catalog_read on public.questions
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.question_options;
create policy lexarena_public_catalog_read on public.question_options
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.glossary_terms;
create policy lexarena_public_catalog_read on public.glossary_terms
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.glossary_keywords;
create policy lexarena_public_catalog_read on public.glossary_keywords
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.legal_cases;
create policy lexarena_public_catalog_read on public.legal_cases
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.case_arguments;
create policy lexarena_public_catalog_read on public.case_arguments
  for select to anon, authenticated using (true);
drop policy if exists lexarena_public_catalog_read on public.shop_items;
create policy lexarena_public_catalog_read on public.shop_items
  for select to anon, authenticated using (true);
