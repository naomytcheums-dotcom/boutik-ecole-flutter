-- Inviter à une campagne d'évaluation un profil gardé dans le vivier de l'organisation, sans connaître son e-mail.
-- Additif et rejouable : une seule fonction ajoutée, aucune table ni donnée modifiée.
-- p_user null : sert à vérifier que la fonction existe (l'application n'affiche le vivier que dans ce cas).
-- Retour arrière : drop function assessment_campaign_invite_profile(uuid, uuid);

create or replace function assessment_campaign_invite_profile(p_campaign uuid, p_user uuid default null) returns text
language plpgsql security definer set search_path = public as $$
declare c assessment_campaigns; v_name text;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into c from assessment_campaigns where id = p_campaign;
  if c.id is null or not _assessment_org_can(c.org_id, true) then raise exception 'Campagne introuvable'; end if;
  perform _assessment_org_owner(c.org_id, true);
  if c.status = 'close' then raise exception 'Cette campagne est close'; end if;
  if p_user is null then return 'ready'; end if;
  -- seuls les profils du vivier de CETTE organisation, encore visibles et éligibles
  if not exists (select 1 from talent_list_members m join talent_lists l on l.id = m.list_id join profiles p on p.id = m.student_id
                  where l.org_id = c.org_id and m.student_id = p_user and p_user <> c.org_id and _talent_listable(p_user)
                    and not coalesce(p.suspended, false) and p.role::text in ('student', 'client')) then
    raise exception 'Ce profil n''est pas dans votre vivier';
  end if;
  insert into assessment_campaign_invites (campaign_id, candidate_id) values (c.id, p_user) on conflict do nothing;
  if found then
    select coalesce((select company_name from company_profiles where owner_id = c.org_id), (select name from profiles where id = c.org_id), 'Une organisation') into v_name;
    perform notify_user(p_user, 'assessment', 'Invitation à une évaluation',
      v_name || ' vous invite à la campagne « ' || left(c.title, 80) || ' ». Vous restez libre de la passer ou non ; aucun résultat n''est partagé sans votre accord.',
      jsonb_build_object('campaign', c.id));
  end if;
  return 'invited';
end $$;

revoke all on function assessment_campaign_invite_profile(uuid, uuid) from public, anon;
grant execute on function assessment_campaign_invite_profile(uuid, uuid) to authenticated;
