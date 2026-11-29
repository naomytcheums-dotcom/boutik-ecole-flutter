-- Mentorat réservé aux anciens (alumni) : un étudiant peut chercher un mentor ; il devient mentor après vérification de son diplôme.
--  Avant : une carte d'étudiant ou un certificat de scolarité suffisaient à publier un profil mentor.
--  Après : seul un diplôme vérifié (ou un compte d'équipe) publie automatiquement le profil ; un étudiant sans diplôme vérifié ne peut pas
--  en créer. Les organisations (professionnels) gardent la possibilité de proposer un profil, validé par l'équipe.
--  Les profils d'étudiants sans diplôme vérifié et publiés automatiquement repassent « en attente » : aucune ligne n'est supprimée.
-- Rejouable. Retour arrière : réappliquer _mentor_has_proof et mentor_save de 20261117080200_s8_mentors_verification.sql ; drop function alumni_status().

create or replace function _mentor_has_proof(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from user_documents d where d.owner_id = p_user and d.status = 'verified' and d.kind = 'diploma')
      or exists (select 1 from profiles p where p.id = p_user and p.role::text in ('admin', 'support', 'dept') and not coalesce(p.suspended, false))
$$;
revoke all on function _mentor_has_proof(uuid) from public, anon, authenticated;

-- 'alumni' : diplôme vérifié ; 'pending' : diplôme déposé, pas encore vérifié ; 'student' : étudiant sans diplôme déposé ; 'other' : autre compte.
create or replace function alumni_status() returns text
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then return 'other'; end if;
  if exists (select 1 from user_documents d where d.owner_id = auth.uid() and d.status = 'verified' and d.kind = 'diploma') then return 'alumni'; end if;
  if coalesce(current_role_name()::text, '') <> 'student' then return 'other'; end if;
  if exists (select 1 from user_documents d where d.owner_id = auth.uid() and d.status = 'pending' and d.kind = 'diploma') then return 'pending'; end if;
  return 'student';
end $$;
revoke all on function alumni_status() from public, anon;
grant execute on function alumni_status() to authenticated;

create or replace function mentor_save(p_works_at text, p_promo text, p_topics text[], p_bio text, p_availability text default 'available', p_evening boolean default false, p_active boolean default true) returns void
language plpgsql security definer set search_path = public as $$
declare v_topics text[]; v_old text; v_status text; r record;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if coalesce(current_role_name()::text, '') in ('client', 'visitor', '') then raise exception 'Réservé aux anciens étudiants et aux professionnels'; end if;
  if current_role_name()::text = 'student' and not _mentor_has_proof(auth.uid()) then
    raise exception 'Devenir mentor est réservé aux anciens : déposez votre diplôme, puis revenez dès qu''il est vérifié';
  end if;
  if char_length(btrim(coalesce(p_works_at, ''))) < 2 then raise exception 'Indiquez où vous travaillez maintenant'; end if;
  select array_agg(btrim(t)) into v_topics from unnest(coalesce(p_topics, '{}'::text[])) t where char_length(btrim(t)) between 2 and 60;
  if v_topics is null or cardinality(v_topics) not between 1 and 10 then raise exception 'Indiquez de 1 à 10 sujets sur lesquels vous pouvez aider'; end if;
  if p_availability not in ('this_week', 'available', 'busy') then raise exception 'Disponibilité inconnue'; end if;
  select status into v_old from mentor_profiles where user_id = auth.uid();
  v_status := case when _mentor_has_proof(auth.uid()) or v_old = 'verified' then 'verified' else 'pending' end;
  insert into mentor_profiles (user_id, works_at, promo, topics, bio, availability, evening, active, status, verified_at)
  values (auth.uid(), btrim(p_works_at), left(btrim(coalesce(p_promo, '')), 40), v_topics, left(btrim(coalesce(p_bio, '')), 600), p_availability, coalesce(p_evening, false), coalesce(p_active, true),
          v_status, case when v_status = 'verified' then now() end)
  on conflict (user_id) do update set works_at = excluded.works_at, promo = excluded.promo, topics = excluded.topics, bio = excluded.bio, availability = excluded.availability,
    evening = excluded.evening, active = excluded.active, status = excluded.status, verified_at = coalesce(mentor_profiles.verified_at, excluded.verified_at);
  if v_status = 'pending' and v_old is distinct from 'pending' then
    for r in select id from profiles where role::text in ('admin', 'support') and not coalesce(suspended, false) loop
      perform notify_user(r.id, 'verification', 'Profil mentor à vérifier', display_name(auth.uid()) || ' demande à devenir mentor : ' || left(btrim(p_works_at), 80) || '.', jsonb_build_object('mentor', auth.uid()));
    end loop;
  end if;
end $$;

-- étudiants publiés automatiquement sur une simple carte d'étudiant (jamais validés à la main) : à nouveau « en attente »
update mentor_profiles m set status = 'pending', verified_at = null
where m.status = 'verified' and m.reviewed_by is null and not _mentor_has_proof(m.user_id)
  and exists (select 1 from profiles p where p.id = m.user_id and p.role::text = 'student');
