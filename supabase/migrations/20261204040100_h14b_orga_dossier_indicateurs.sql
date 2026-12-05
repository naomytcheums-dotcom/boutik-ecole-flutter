-- H14b · lot ORGA (2/2) : dossier de mission lu par UNE fonction (F-038) et indicateurs réels d'une organisation (F-030).
--  * my_dossiers() : les dossiers où la personne est le client, un membre de l'équipe de l'organisation cliente, ou le prestataire retenu.
--  * mission_dossier(p_mission) : en-tête, messages (avec auteur, fichier joint), fichiers, droit d'écrire. Refus clair (« Dossier introuvable ») pour toute autre personne.
--    Remplace les cinq lectures de tables de l'ancienne fenêtre (missions, propositions, messages, fichiers, besoins) dont un refus ou une panne affichait une erreur sèche.
--  * company_indicators(p_owner) : stages, recrutements, missions, collaborations ; lecture par l'équipe de l'organisation, le personnel habilité, ou publique si la fiche
--    est approuvée (chiffres agrégés, aucune identité).
-- Strictement additif. Retour arrière : drop function my_dossiers(), mission_dossier(uuid), company_indicators(uuid).

create or replace function my_dossiers() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
        'id', m.id, 'number', m.number, 'title', coalesce(m.title, m.number), 'status', m.status, 'kind', m.kind, 'updated_at', m.updated_at,
        'role', case when m.client_id = auth.uid() then 'client' when company_role_of(m.client_id) is not null then 'team' else 'provider' end,
        'counterpart', case when m.client_id = auth.uid() or company_role_of(m.client_id) is not null
                            then (select display_name(p.author_id) from mission_proposals p where p.mission_id = m.id and p.status = 'accepted' limit 1)
                            else coalesce((select c.company_name from company_profiles c where c.owner_id = m.client_id), display_name(m.client_id)) end,
        'messages', (select count(*)::int from mission_messages x where x.mission_id = m.id),
        'last_message_at', (select max(x.created_at) from mission_messages x where x.mission_id = m.id)) order by m.updated_at desc)
    from (select * from missions
           where status in ('assigned', 'in_progress', 'delivered', 'closed')
             and (client_id = auth.uid() or company_role_of(client_id) is not null
                  or exists (select 1 from mission_proposals p where p.mission_id = missions.id and p.author_id = auth.uid() and p.status = 'accepted'))
           order by updated_at desc limit 100) m
  ), '[]'::jsonb);
end $$;
revoke all on function my_dossiers() from public, anon;
grant execute on function my_dossiers() to authenticated;

create or replace function mission_dossier(p_mission uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare m missions%rowtype; v_role text; v_counter text; v_party boolean;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into m from missions where id = p_mission;
  if not found or not is_mission_participant(p_mission) then raise exception 'Dossier introuvable'; end if;
  v_role := case when m.client_id = auth.uid() then 'client' when company_role_of(m.client_id) is not null then 'team'
                 when exists (select 1 from mission_proposals p where p.mission_id = m.id and p.author_id = auth.uid() and p.status = 'accepted') then 'provider' else 'staff' end;
  v_counter := case when v_role in ('client', 'team', 'staff') then (select display_name(p.author_id) from mission_proposals p where p.mission_id = m.id and p.status = 'accepted' limit 1)
                    else coalesce((select c.company_name from company_profiles c where c.owner_id = m.client_id), display_name(m.client_id)) end;
  v_party := is_mission_party(p_mission) and m.status in ('assigned', 'in_progress', 'delivered');
  return jsonb_build_object(
    'mission', jsonb_build_object('id', m.id, 'number', m.number, 'title', coalesce(m.title, m.number), 'status', m.status, 'kind', m.kind, 'role', v_role, 'counterpart', v_counter),
    'can_write', v_party,
    'messages', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'body', x.body, 'sender_id', x.sender_id, 'sender_name', display_name(x.sender_id), 'mine', x.sender_id = auth.uid(),
            'created_at', x.created_at, 'file', case when f.id is null then null else jsonb_build_object('id', f.id, 'name', f.name, 'path', f.path, 'mime', f.mime) end) order by x.created_at, x.id)
          from (select * from mission_messages where mission_id = m.id order by created_at desc, id desc limit 300) x left join files f on f.id = x.file_id), '[]'::jsonb),
    'files', coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'name', f.name, 'path', f.path, 'mime', f.mime, 'size_bytes', f.size_bytes, 'created_at', f.created_at,
            'owner_name', display_name(f.owner_id)) order by f.created_at desc)
          from (select * from files where scope = 'mission' and ref = m.id order by created_at desc limit 200) f), '[]'::jsonb));
end $$;
revoke all on function mission_dossier(uuid) from public, anon;
grant execute on function mission_dossier(uuid) to authenticated;

create or replace function company_indicators(p_owner uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_owner uuid := coalesce(p_owner, auth.uid()); v_mine boolean := false; c company_profiles%rowtype; v_has boolean := false;
begin
  if v_owner is null then return null; end if;
  select * into c from company_profiles where owner_id = v_owner;
  v_has := found;
  if v_uid is not null then v_mine := v_uid = v_owner or company_role_of(v_owner) is not null or _staff_perm(array['support.requests']); end if;
  if not v_mine then
    if not v_has or c.status <> 'approved' or exists (select 1 from profiles where id = v_owner and coalesce(suspended, false)) then return null; end if;
  end if;
  return jsonb_build_object(
    'owner_id', v_owner,
    'stages_posted', (select count(*)::int from opportunities o where o.poster_id = v_owner and o.kind = 'stage' and o.status in ('published', 'closed')),
    'stages_filled', (select count(*)::int from opportunity_applications a join opportunities o on o.id = a.opportunity_id where o.poster_id = v_owner and o.kind = 'stage' and a.status = 'hired'),
    'jobs_posted', (select count(*)::int from opportunities o where o.poster_id = v_owner and o.kind = 'emploi' and o.status in ('published', 'closed')),
    'jobs_filled', (select count(*)::int from opportunity_applications a join opportunities o on o.id = a.opportunity_id where o.poster_id = v_owner and o.kind = 'emploi' and a.status = 'hired'),
    'hired_total', (select count(*)::int from opportunity_applications a join opportunities o on o.id = a.opportunity_id where o.poster_id = v_owner and a.status = 'hired'),
    'missions_given', (select count(*)::int from missions where client_id = v_owner and status in ('assigned', 'in_progress', 'delivered', 'closed')),
    'missions_done', (select count(*)::int from missions where client_id = v_owner and status = 'closed'),
    'collaborations', (select count(distinct x.pid)::int from (
        select a.provider_id as pid from mission_agreements a where a.client_id = v_owner
        union select ap.applicant_id from opportunity_applications ap join opportunities o on o.id = ap.opportunity_id where o.poster_id = v_owner and ap.status = 'hired'
        union select mp.author_id from mission_proposals mp join missions mi on mi.id = mp.mission_id where mi.client_id = v_owner and mp.status = 'accepted') x));
end $$;
revoke all on function company_indicators(uuid) from public;
grant execute on function company_indicators(uuid) to anon, authenticated;
