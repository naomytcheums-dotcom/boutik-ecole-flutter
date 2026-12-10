-- Additif : suivre un département, mentions « Publié par / Validé par », rubriques de la page publique.

create table if not exists dept_follows (
  department_id uuid not null references departments(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (department_id, user_id)
);
create index if not exists dept_follows_user_idx on dept_follows (user_id);
alter table dept_follows enable row level security;
revoke all on dept_follows from anon, authenticated;

create or replace function dept_follow(p_dept uuid, p_follow boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if not exists (select 1 from departments where id = p_dept and status = 'verified' and public_page) then raise exception 'Département introuvable'; end if;
  if p_follow then
    insert into dept_follows (department_id, user_id) values (p_dept, auth.uid()) on conflict do nothing;
  else
    delete from dept_follows where department_id = p_dept and user_id = auth.uid();
  end if;
end $$;
revoke all on function dept_follow(uuid, boolean) from public, anon;
grant execute on function dept_follow(uuid, boolean) to authenticated;

-- Les abonnés sont prévenus d'une publication réellement publiée (une seule fois, jamais l'auteur).
create or replace function _trg_dept_post_followers() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record; d text;
begin
  if new.status = 'published' and (tg_op = 'INSERT' or old.status is distinct from 'published') then
    select name into d from departments where id = new.department_id;
    for r in select user_id from dept_follows where department_id = new.department_id and user_id <> new.author_id loop
      perform notify_user(r.user_id, 'department', 'Nouvelle publication : ' || d, new.title, jsonb_build_object('department', new.department_id, 'post', new.id));
    end loop;
  end if;
  return new;
end $$;
revoke all on function _trg_dept_post_followers() from public, anon, authenticated;
drop trigger if exists dept_post_followers on dept_posts;
create trigger dept_post_followers after insert or update of status on dept_posts for each row execute function _trg_dept_post_followers();

create or replace function dept_page_public(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d departments; v_inst text;
begin
  select * into d from departments where id = p_dept and status = 'verified' and public_page;
  if not found then return null; end if;
  select name into v_inst from institutions where id = d.institution_id;
  return jsonb_build_object('id', d.id, 'name', d.name, 'description', d.description, 'mission', d.mission, 'contact_email', d.contact_email, 'website', d.website,
    'institution', v_inst, 'institution_id', d.institution_id,
    'followers', (select count(*) from dept_follows f where f.department_id = d.id),
    'following', exists (select 1 from dept_follows f where f.department_id = d.id and f.user_id = auth.uid()),
    'programs', coalesce((select jsonb_agg(jsonb_build_object('name', g.name, 'level', g.level, 'description', g.description) order by g.name) from inst_programs g where g.department_id = d.id), '[]'::jsonb),
    'teachers', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', display_name(p.id), 'grade', t.grade, 'field', t.field) order by p.name)
      from teacher_profiles t join profiles p on p.id = t.user_id where p.department_id = d.id and _is_teacher(p.id)), '[]'::jsonb),
    'posts', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'body', p.body, 'published_at', p.published_at,
        'published_by', 'Département ' || d.name, 'author', display_name(p.author_id),
        'validated_by', case
            when p.validated_by is null then null
            when p.kind = 'official' then coalesce(v_inst, 'Université')
            else 'Département ' || d.name end) order by p.published_at desc)
      from (select * from dept_posts where department_id = d.id and status = 'published' order by published_at desc limit 100) p), '[]'::jsonb));
end $$;
revoke all on function dept_page_public(uuid) from public;
grant execute on function dept_page_public(uuid) to anon, authenticated;
