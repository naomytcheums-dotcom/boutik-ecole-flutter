-- F-037 · Les diplômes VALIDÉS deviennent une rubrique du Passeport Talent 360° : privée par défaut, la personne choisit qui la voit.
-- Ni numéro, ni nom du document, ni scan ; le lien public n'est donné que si le partage par QR du diplôme est activé.
-- Un dossier en cours, refusé ou révoqué n'y figure jamais. Additive et rejouable.
-- Retour arrière : recréer les trois fonctions depuis 20261126060100 et remettre la contrainte d'origine (supprimer d'abord les lignes « diplomes »).

alter table talent_passport_shares drop constraint if exists talent_passport_shares_section_check;
alter table talent_passport_shares add constraint talent_passport_shares_section_check
  check (section in ('identite', 'competences', 'realisations', 'certificats', 'diplomes', 'missions', 'disponibilites'));

create or replace function talent_passport_share_set(p_section text, p_audience text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if p_section not in ('identite', 'competences', 'realisations', 'certificats', 'diplomes', 'missions', 'disponibilites') then raise exception 'Rubrique inconnue'; end if;
  if p_audience not in ('prive', 'organisations', 'connectes') then raise exception 'Choix de partage inconnu'; end if;
  insert into talent_passport_shares (owner_id, section, audience) values (auth.uid(), p_section, p_audience)
  on conflict (owner_id, section) do update set audience = excluded.audience, updated_at = now();
  return talent_passport_share_get();
end $$;

create or replace function talent_passport_share_get() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_object_agg(s.section, coalesce(h.audience, 'prive'))
                   from unnest(array['identite', 'competences', 'realisations', 'certificats', 'diplomes', 'missions', 'disponibilites']) s(section)
                   left join talent_passport_shares h on h.owner_id = auth.uid() and h.section = s.section), '{}'::jsonb);
end $$;

create or replace function talent_passport_360(p_user uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_user uuid := coalesce(p_user, auth.uid()); v_own boolean; p profiles%rowtype; v_class text; v_full boolean; v_sections jsonb := '{}'::jsonb; v_ok boolean;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if v_user is null then return null; end if;
  v_own := v_user = auth.uid();
  v_class := _viewer_class();
  if v_class = 'suspended' then raise exception 'Compte suspendu'; end if;
  select * into p from profiles where id = v_user and not coalesce(suspended, false);
  if p.id is null or not profile_visible(v_user) then return null; end if;
  if not v_own and v_class = 'org_locked' and p.role::text = 'student' then return null; end if;
  v_full := v_own or v_class in ('staff', 'other') or (v_class = 'org_ok' and (p.role::text <> 'student' or _cv_published(v_user)));

  v_ok := _passport_audience_ok(v_user, 'identite');
  v_sections := v_sections || jsonb_build_object('identite', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true,
    'headline', coalesce((select headline from talent_passport_profile where owner_id = v_user), ''), 'summary', coalesce((select summary from talent_passport_profile where owner_id = v_user), ''),
    'department', coalesce(p.department, ''), 'institution', coalesce(p.institution, ''), 'city', coalesce(p.city, ''), 'avatar_url', p.avatar_url, 'certified', p.certification::text = 'approved') end);

  v_ok := _passport_audience_ok(v_user, 'competences');
  v_sections := v_sections || jsonb_build_object('competences', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true, 'items', coalesce((
      select jsonb_agg(jsonb_build_object('id', s.id, 'domain', s.domain, 'job', s.job, 'skill', s.skill, 'level', s.level, 'years', s.years,
                                          'description', case when v_own then s.description else '' end,
                                          'has_proof', s.proof_document_id is not null, 'proof_verified', coalesce(d.status = 'verified', false))
                       order by _talent_level_rank(s.level) desc, s.created_at)
      from talent_skills s left join user_documents d on d.id = s.proof_document_id where s.owner_id = v_user), '[]'::jsonb)) end);

  v_ok := _passport_audience_ok(v_user, 'realisations');
  v_sections := v_sections || jsonb_build_object('realisations', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true, 'items', coalesce((
      select jsonb_agg(jsonb_build_object('id', x.id, 'title', x.title, 'category', x.category, 'happened_on', x.happened_on, 'description', left(x.description, 400),
                                          'url', case when x.url ~* '^https://' then x.url else '' end) order by x.created_at desc)
      from (select * from portfolio_items where owner_id = v_user and kind = 'realisation' order by created_at desc limit 20) x), '[]'::jsonb)) end);

  v_ok := _passport_audience_ok(v_user, 'certificats');
  v_sections := v_sections || jsonb_build_object('certificats', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true, 'items', coalesce((
      select jsonb_agg(jsonb_build_object('code', c.code, 'subject_kind', c.subject_kind, 'title', c.subject_title, 'issued_at', c.issued_at) order by c.issued_at desc)
      from certificates c where c.holder_id = v_user and not c.revoked), '[]'::jsonb)) end);

  v_ok := _passport_audience_ok(v_user, 'missions');
  v_sections := v_sections || jsonb_build_object('missions', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true, 'items', coalesce((
      select jsonb_agg(jsonb_build_object('title', m.title, 'status', m.status, 'ended_on', m.updated_at::date) order by m.updated_at desc)
      from missions m join mission_proposals mp on mp.mission_id = m.id and mp.author_id = v_user and mp.status = 'accepted'
      where m.status in ('delivered', 'closed')), '[]'::jsonb)) end);

  v_ok := _passport_audience_ok(v_user, 'disponibilites');
  v_sections := v_sections || jsonb_build_object('disponibilites', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true,
    'availability', (select jsonb_build_object('kinds', to_jsonb(a.kinds), 'note', case when v_own then a.note else left(a.note, 300) end, 'available_from', a.available_from) from student_availability a where a.user_id = v_user),
    'languages', coalesce((select jsonb_agg(jsonb_build_object('language', l.language, 'level', l.level) order by l.language) from student_languages l where l.user_id = v_user), '[]'::jsonb)) end);

  v_ok := _passport_audience_ok(v_user, 'diplomes');
  v_sections := v_sections || jsonb_build_object('diplomes', case when not v_ok then jsonb_build_object('shared', false) else jsonb_build_object('shared', true, 'items', coalesce((
      select jsonb_agg(jsonb_build_object('kind', x.kind, 'title', x.title, 'awarding_body', x.awarding_body, 'award_date', x.award_date, 'verified_at', x.verified_at,
                                          'public_ref', case when x.share_enabled then x.public_ref end) order by x.award_date desc nulls last)
      from diploma_dossiers x where x.owner_id = v_user and x.status = 'verified'), '[]'::jsonb)) end);

  return jsonb_build_object('user_id', v_user, 'own', v_own, 'name', case when v_full then p.name else _short_name(p.name) end,
    'shares', case when v_own then talent_passport_share_get() else null end, 'sections', v_sections);
end $$;

revoke all on function talent_passport_share_set(text, text), talent_passport_share_get(), talent_passport_360(uuid) from public, anon;
grant execute on function talent_passport_share_set(text, text), talent_passport_share_get(), talent_passport_360(uuid) to authenticated;
